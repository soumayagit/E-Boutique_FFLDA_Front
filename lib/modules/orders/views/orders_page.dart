import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String kOrdersApiUrl = 'http://localhost:3000/api/v1';

class OrderModel {
  final String id;
  final String status;
  final String paymentStatus;
  final double total;
  final double shippingCost;
  final DateTime createdAt;
  final List<OrderItemModel> items;
  final OrderAddress address;

  OrderModel({
    required this.id,
    required this.status,
    required this.paymentStatus,
    required this.total,
    required this.shippingCost,
    required this.createdAt,
    required this.items,
    required this.address,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) => OrderModel(
        id:            json['id'],
        status:        json['status'],
        paymentStatus: json['paymentStatus'] ?? 'PENDING',
        total:         double.parse(json['total'].toString()),
        shippingCost:  double.parse(json['shippingCost'].toString()),
        createdAt:     DateTime.parse(json['createdAt']),
        items:         (json['items'] as List<dynamic>? ?? [])
            .map((i) => OrderItemModel.fromJson(i))
            .toList(),
        address: OrderAddress.fromJson(json['address'] ?? {}),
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

class OrdersController extends GetxController {
  final orders    = <OrderModel>[].obs;
  final isLoading = false.obs;
  final error     = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadOrders();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  Future<void> loadOrders() async {
    isLoading.value = true;
    error.value     = '';
    try {
      final token    = await _getToken();
      final response = await http.get(
        Uri.parse('$kOrdersApiUrl/orders'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        orders.assignAll(data.map((j) => OrderModel.fromJson(j)).toList());
      } else {
        error.value = 'Impossible de charger les commandes';
      }
    } catch (e) {
      error.value = 'Erreur de connexion';
    } finally {
      isLoading.value = false;
    }
  }

  int get totalCount     => orders.length;
  int get deliveredCount => orders.where((o) => o.status == 'DELIVERED').length;
  int get activeCount    => orders.where((o) =>
      o.status != 'DELIVERED' && o.status != 'CANCELLED').length;
}

Color statusColor(String status) {
  switch (status) {
    case 'CONFIRMED': return const Color(0xFF185FA5);
    case 'SHIPPED':   return const Color(0xFF854F0B);
    case 'DELIVERED': return const Color(0xFF085041);
    case 'CANCELLED': return const Color(0xFFA32D2D);
    default:          return const Color(0xFF5F5E5A);
  }
}

Color statusBg(String status) {
  switch (status) {
    case 'CONFIRMED': return const Color(0xFFE8F3FD);
    case 'SHIPPED':   return const Color(0xFFFAEEDA);
    case 'DELIVERED': return const Color(0xFFE1F5EE);
    case 'CANCELLED': return const Color(0xFFFCEBEB);
    default:          return const Color(0xFFF1EFE8);
  }
}

IconData statusIcon(String status) {
  switch (status) {
    case 'CONFIRMED': return Icons.check_circle_outline;
    case 'SHIPPED':   return Icons.local_shipping_outlined;
    case 'DELIVERED': return Icons.inventory_2_outlined;
    case 'CANCELLED': return Icons.cancel_outlined;
    default:          return Icons.access_time_outlined;
  }
}

String statusLabel(String status) {
  switch (status) {
    case 'PENDING':   return 'En attente';
    case 'CONFIRMED': return 'Confirmée';
    case 'SHIPPED':   return 'Expédiée';
    case 'DELIVERED': return 'Livrée';
    case 'CANCELLED': return 'Annulée';
    default:          return status;
  }
}

String formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  static const Color primaryDark = Color(0xFF0D1B3E);
  static const Color primaryRed  = Color(0xFFE30613);

  late final OrdersController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(OrdersController());
  }

  @override
  void dispose() {
    Get.delete<OrdersController>(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(
                      child: CircularProgressIndicator(color: primaryDark));
                }
                if (controller.error.value.isNotEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline,
                            color: Colors.grey, size: 48),
                        const SizedBox(height: 12),
                        Text(controller.error.value,
                            style: const TextStyle(color: Colors.grey)),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: controller.loadOrders,
                          style: ElevatedButton.styleFrom(
                              backgroundColor: primaryDark),
                          child: const Text('Réessayer',
                              style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );
                }
                if (controller.orders.isEmpty) return _buildEmpty();
                return RefreshIndicator(
                  onRefresh: controller.loadOrders,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _buildStats(),
                        const SizedBox(height: 16),
                        ...controller.orders
                            .map((o) => _buildOrderCard(o, context)),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      color: primaryDark,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text('Mes commandes',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700)),
          ),
          GestureDetector(
            onTap: controller.loadOrders,
            child: const Icon(Icons.refresh, color: Colors.white, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    return Obx(() => Row(
      children: [
        Expanded(child: _buildStatCard('${controller.totalCount}',
            'Total', const Color(0xFFF1EFE8), const Color(0xFF444441))),
        const SizedBox(width: 10),
        Expanded(child: _buildStatCard('${controller.deliveredCount}',
            'Livrées', const Color(0xFFE1F5EE), const Color(0xFF085041))),
        const SizedBox(width: 10),
        Expanded(child: _buildStatCard('${controller.activeCount}',
            'En cours', const Color(0xFFFAEEDA), const Color(0xFF633806))),
      ],
    ));
  }

  Widget _buildStatCard(String value, String label, Color bg, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w700, color: textColor)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 12, color: textColor)),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text('Aucune commande',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w600, color: Colors.grey)),
          const SizedBox(height: 8),
          Text('Vos commandes apparaîtront ici',
              style: TextStyle(fontSize: 14, color: Colors.grey[400])),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Get.offAllNamed('/home'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryDark,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Commencer mes achats',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // ← CORRECTION : return ajouté + context passé en paramètre
  Widget _buildOrderCard(OrderModel order, BuildContext context) {
    final color = statusColor(order.status);
    final bg    = statusBg(order.status);
    final icon  = statusIcon(order.status);
    final label = statusLabel(order.status);
    final count = order.items.length;

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => OrderDetailPage(order: order)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF0F0F0)),
        ),
        child: Row(
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'N° ${order.id.substring(0, 8).toUpperCase()}',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: primaryDark),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(label,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: color)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$count article${count > 1 ? 's' : ''} · ${formatDate(order.createdAt)}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${order.total.toStringAsFixed(2)} €',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: primaryRed)),
                const SizedBox(height: 4),
                const Icon(Icons.chevron_right, color: Colors.grey, size: 18),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class OrderDetailPage extends StatelessWidget {
  final OrderModel order;
  const OrderDetailPage({super.key, required this.order});

  static const Color primaryDark = Color(0xFF0D1B3E);
  static const Color primaryRed  = Color(0xFFE30613);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildStatusCard(),
                    const SizedBox(height: 12),
                    _buildItemsCard(),
                    const SizedBox(height: 12),
                    _buildAddressCard(),
                    const SizedBox(height: 12),
                    _buildTotalCard(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      color: primaryDark,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Commande ${order.id.substring(0, 8).toUpperCase()}',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    final color = statusColor(order.status);
    final bg    = statusBg(order.status);
    final label = statusLabel(order.status);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF0F0F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Statut',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: primaryDark)),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(label,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: color)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined,
                  color: Colors.grey, size: 15),
              const SizedBox(width: 6),
              Text('Commandé le ${formatDate(order.createdAt)}',
                  style: const TextStyle(fontSize: 13, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 16),
          _buildTimeline(),
        ],
      ),
    );
  }

  Widget _buildTimeline() {
    final statuses = ['PENDING', 'CONFIRMED', 'SHIPPED', 'DELIVERED'];
    final labels   = ['En attente', 'Confirmée', 'Expédiée', 'Livrée'];
    final currentIndex = order.status == 'CANCELLED'
        ? 0
        : statuses.indexOf(order.status);

    return Row(
      children: List.generate(statuses.length * 2 - 1, (i) {
        if (i.isOdd) {
          final stepIndex = i ~/ 2;
          final isDone = currentIndex > stepIndex;
          return Expanded(
            child: Container(
              height: 2,
              color: isDone
                  ? const Color(0xFF1D9E75)
                  : const Color(0xFFE0E0E0),
            ),
          );
        }
        final stepIndex = i ~/ 2;
        final isDone   = currentIndex > stepIndex;
        final isActive = currentIndex == stepIndex;

        return Column(
          children: [
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDone
                    ? const Color(0xFF1D9E75)
                    : isActive ? primaryDark : const Color(0xFFE0E0E0),
              ),
              child: Center(
                child: isDone
                    ? const Icon(Icons.check, color: Colors.white, size: 14)
                    : Text('${stepIndex + 1}',
                        style: TextStyle(
                            fontSize: 11,
                            color: isActive ? Colors.white : Colors.grey,
                            fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 4),
            Text(labels[stepIndex],
                style: TextStyle(
                    fontSize: 10,
                    color: isDone || isActive ? primaryDark : Colors.grey,
                    fontWeight: isDone || isActive
                        ? FontWeight.w600
                        : FontWeight.normal)),
          ],
        );
      }),
    );
  }

  Widget _buildItemsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF0F0F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Articles commandés',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: primaryDark)),
          const SizedBox(height: 14),
          ...order.items.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF1F8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.shopping_bag_outlined,
                      color: primaryDark, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.productName,
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: primaryDark)),
                      if (item.size != null)
                        Text('Taille : ${item.size}',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey)),
                      Text('Qté : ${item.quantity}',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
                Text('${item.subtotal.toStringAsFixed(2)} €',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: primaryRed)),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildAddressCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF0F0F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Adresse de livraison',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: primaryDark)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_outlined, color: primaryRed, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${order.address.firstName} ${order.address.lastName}',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: primaryDark),
                    ),
                    const SizedBox(height: 2),
                    Text(order.address.address,
                        style: const TextStyle(fontSize: 13, color: Colors.grey)),
                    Text(
                      '${order.address.postalCode} ${order.address.city}',
                      style: const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                    if (order.address.phone != null &&
                        order.address.phone!.isNotEmpty)
                      Text(order.address.phone!,
                          style: const TextStyle(
                              fontSize: 13, color: Colors.grey)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTotalCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF0F0F0)),
      ),
      child: Column(
        children: [
          _buildRow('Sous-total',
              '${(order.total - order.shippingCost).toStringAsFixed(2)} €'),
          const SizedBox(height: 8),
          _buildRow('Livraison',
              '${order.shippingCost.toStringAsFixed(2)} €'),
          const Divider(height: 20, thickness: 0.5),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700, color: primaryDark)),
              Text('${order.total.toStringAsFixed(2)} €',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800, color: primaryRed)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        Text(value,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: primaryDark)),
      ],
    );
  }
}