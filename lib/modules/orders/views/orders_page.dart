import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/order_model.dart';

const String kOrdersApiUrl = 'http://localhost:3000/api/v1';

// ── Modèles ───────────────────────────────────────────────────────────────────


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

// ── Controller ────────────────────────────────────────────────────────────────

class OrdersController extends GetxController {
  final orders    = <OrderModel>[].obs;
  final isLoading = false.obs;
  final error     = ''.obs;
  bool  isAdmin   = false;

  @override
  void onInit() {
    super.onInit();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  Future<void> loadOrders({bool isAdmin = false}) async {
    this.isAdmin    = isAdmin;
    isLoading.value = true;
    error.value     = '';
    try {
      final token = await _getToken();
      final url   = isAdmin
          ? '$kOrdersApiUrl/orders/admin/all'
          : '$kOrdersApiUrl/orders';
      final response = await http.get(
        Uri.parse(url),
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

  Future<void> updateStatus(String orderId, String status) async {
    try {
      final token    = await _getToken();
      final response = await http.put(
        Uri.parse('$kOrdersApiUrl/orders/admin/$orderId/status'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'status': status}),
      );
      if (response.statusCode == 200) {
        await loadOrders(isAdmin: isAdmin);
        Get.snackbar(
          'Succès', 'Statut mis à jour',
          backgroundColor: const Color(0xFF1D9E75),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        );
      } else {
        Get.snackbar('Erreur', 'Impossible de modifier le statut',
            backgroundColor: const Color(0xFFE30613),
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
            margin: const EdgeInsets.all(16));
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Erreur de connexion',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16));
    }
  }

  int get totalCount     => orders.length;
  int get deliveredCount => orders.where((o) => o.status == 'DELIVERED').length;
  int get activeCount    => orders.where((o) =>
      o.status != 'DELIVERED' && o.status != 'CANCELLED').length;
}

// ── Helpers statut commande ───────────────────────────────────────────────────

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

// ── Helpers paiement ──────────────────────────────────────────────────────────

String paymentMethodLabel(String method) {
  switch (method) {
    case 'paypal': return 'PayPal';
    case 'cod':    return 'À la livraison';
    case 'card':   return 'Carte bancaire';
    default:       return method;
  }
}

IconData paymentMethodIcon(String method) {
  switch (method) {
    case 'paypal': return Icons.account_balance_wallet_outlined;
    case 'cod':    return Icons.local_shipping_outlined;
    case 'card':   return Icons.credit_card_outlined;
    default:       return Icons.payment_outlined;
  }
}

String paymentStatusLabel(String status) {
  switch (status) {
    case 'PENDING':   return 'En attente';
    case 'SIMULATED': return 'Simulé (test)';
    case 'PAID':      return 'Payé';
    case 'FAILED':    return 'Échoué';
    case 'REFUNDED':  return 'Remboursé';
    default:          return status;
  }
}

Color paymentStatusColor(String status) {
  switch (status) {
    case 'PAID':      return const Color(0xFF085041);
    case 'PENDING':   return const Color(0xFFBA7517);
    case 'SIMULATED': return const Color(0xFF185FA5);
    case 'FAILED':    return const Color(0xFFA32D2D);
    case 'REFUNDED':  return const Color(0xFF5F5E5A);
    default:          return const Color(0xFF5F5E5A);
  }
}

Color paymentStatusBg(String status) {
  switch (status) {
    case 'PAID':      return const Color(0xFFE1F5EE);
    case 'PENDING':   return const Color(0xFFFAEEDA);
    case 'SIMULATED': return const Color(0xFFE6F1FB);
    case 'FAILED':    return const Color(0xFFFCEBEB);
    case 'REFUNDED':  return const Color(0xFFF1EFE8);
    default:          return const Color(0xFFF1EFE8);
  }
}

String formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

// ── Page liste commandes ──────────────────────────────────────────────────────

class OrdersPage extends StatefulWidget {
  final bool isAdmin;
  const OrdersPage({super.key, this.isAdmin = false});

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
    controller = Get.isRegistered<OrdersController>()
        ? Get.find<OrdersController>()
        : Get.put(OrdersController());
    controller.loadOrders(isAdmin: widget.isAdmin);
  }

  @override
  void dispose() {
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
                          onPressed: () =>
                              controller.loadOrders(isAdmin: widget.isAdmin),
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
                  onRefresh: () =>
                      controller.loadOrders(isAdmin: widget.isAdmin),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 900),
                        child: Column(
                          children: [
                            _buildStats(),
                            const SizedBox(height: 16),
                            ...controller.orders
                                .map((o) => _buildOrderCard(o, context)),
                          ],
                        ),
                      ),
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
            onTap: () => Navigator.of(context).pop(),
            child: const Icon(Icons.arrow_back,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              widget.isAdmin ? 'Toutes les commandes' : 'Mes commandes',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700),
            ),
          ),
          GestureDetector(
            onTap: () => controller.loadOrders(isAdmin: widget.isAdmin),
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
            'Total', const Color(0xFFD6DCF0), const Color(0xFF0D1B3E))),
        const SizedBox(width: 10),
        Expanded(child: _buildStatCard('${controller.deliveredCount}',
            'Livrées', const Color(0xFFB8E8D4), const Color(0xFF085041))),
        const SizedBox(width: 10),
        Expanded(child: _buildStatCard('${controller.activeCount}',
            'En cours', const Color(0xFFFFE0B2), const Color(0xFFE65100))),
      ],
    ));
  }

  Widget _buildStatCard(
      String value, String label, Color bg, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: textColor.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: textColor)),
          const SizedBox(height: 3),
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: textColor.withOpacity(0.7))),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_outlined,
              size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text('Aucune commande',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey)),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Get.offAllNamed('/home'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryDark,
              padding: const EdgeInsets.symmetric(
                  horizontal: 32, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Retour à la boutique',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(OrderModel order, BuildContext context) {
    final color = statusColor(order.status);
    final bg    = statusBg(order.status);
    final icon  = statusIcon(order.status);
    final label = statusLabel(order.status);
    final count = order.items.length;

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OrderDetailPage(
            order:   order,
            isAdmin: widget.isAdmin,
            onStatusChanged: () =>
                controller.loadOrders(isAdmin: widget.isAdmin),
          ),
        ),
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
                      const SizedBox(width: 6),
                      // Badge méthode paiement
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: paymentStatusBg(order.paymentStatus),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(paymentMethodIcon(order.paymentMethod),
                                size: 11,
                                color: paymentStatusColor(order.paymentStatus)),
                            const SizedBox(width: 4),
                            Text(
                              paymentMethodLabel(order.paymentMethod),
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: paymentStatusColor(order.paymentStatus)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.isAdmin && order.customerName != null
                        ? '${order.customerName} · $count article${count > 1 ? 's' : ''} · ${formatDate(order.createdAt)}'
                        : '$count article${count > 1 ? 's' : ''} · ${formatDate(order.createdAt)}',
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
                const Icon(Icons.chevron_right,
                    color: Colors.grey, size: 18),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Page détail commande ──────────────────────────────────────────────────────

class OrderDetailPage extends StatefulWidget {
  final OrderModel order;
  final bool       isAdmin;
  final VoidCallback? onStatusChanged;

  const OrderDetailPage({
    super.key,
    required this.order,
    this.isAdmin = false,
    this.onStatusChanged,
  });

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  static const Color primaryDark = Color(0xFF0D1B3E);
  static const Color primaryRed  = Color(0xFFE30613);

  late String currentStatus;
  bool isUpdating = false;

  @override
  void initState() {
    super.initState();
    currentStatus = widget.order.status;
  }

  Future<void> _updateStatus(String newStatus) async {
    setState(() => isUpdating = true);
    try {
      final prefs    = await SharedPreferences.getInstance();
      final token    = prefs.getString('access_token');
      final response = await http.put(
        Uri.parse(
            '$kOrdersApiUrl/orders/admin/${widget.order.id}/status'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'status': newStatus}),
      );
      if (response.statusCode == 200) {
        setState(() => currentStatus = newStatus);
        widget.onStatusChanged?.call();
        Get.snackbar(
          'Succès',
          'Statut mis à jour → ${statusLabel(newStatus)}',
          backgroundColor: const Color(0xFF1D9E75),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        );
      } else {
        Get.snackbar('Erreur', 'Impossible de modifier le statut',
            backgroundColor: primaryRed,
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
            margin: const EdgeInsets.all(16));
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Erreur de connexion',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16));
    } finally {
      setState(() => isUpdating = false);
    }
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: Column(
                      children: [
                        _buildStatusCard(),
                        const SizedBox(height: 12),
                        _buildItemsCard(),
                        const SizedBox(height: 12),
                        _buildAddressCard(),
                        const SizedBox(height: 12),
                        _buildPaymentCard(), // ← ajout
                        const SizedBox(height: 12),
                        _buildTotalCard(),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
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
            onTap: () => Navigator.of(context).pop(),
            child: const Icon(Icons.arrow_back,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Commande ${widget.order.id.substring(0, 8).toUpperCase()}',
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
    final color = statusColor(currentStatus);
    final bg    = statusBg(currentStatus);
    final label = statusLabel(currentStatus);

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
              Text(
                  'Commandé le ${formatDate(widget.order.createdAt)}',
                  style: const TextStyle(
                      fontSize: 13, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 16),
          _buildTimeline(),
          if (widget.isAdmin) ...[
            const SizedBox(height: 16),
            const Divider(height: 1, thickness: 0.5),
            const SizedBox(height: 14),
            Row(
              children: const [
                Icon(Icons.settings_outlined,
                    color: Colors.grey, size: 14),
                SizedBox(width: 6),
                Text('Gestion admin — changer le statut',
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500)),
              ],
            ),
            const SizedBox(height: 10),
            isUpdating
                ? const Center(
                    child: CircularProgressIndicator(
                        color: primaryDark, strokeWidth: 2))
                : Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _buildStatusBtn('PENDING',   'En attente'),
                      _buildStatusBtn('CONFIRMED', 'Confirmée'),
                      _buildStatusBtn('SHIPPED',   'Expédiée'),
                      _buildStatusBtn('DELIVERED', 'Livrée'),
                      _buildStatusBtn('CANCELLED', 'Annulée',
                          isCancel: true),
                    ],
                  ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusBtn(String status, String label,
      {bool isCancel = false}) {
    final isActive = currentStatus == status;
    return GestureDetector(
      onTap: isActive ? null : () => _updateStatus(status),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? (isCancel ? const Color(0xFFA32D2D) : primaryDark)
              : isCancel
                  ? const Color(0xFFFCEBEB)
                  : const Color(0xFFF0F2F5),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isCancel
                ? const Color(0xFFA32D2D)
                : isActive
                    ? primaryDark
                    : const Color(0xFFE0E0E0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isActive
                  ? Colors.white
                  : isCancel
                      ? const Color(0xFFA32D2D)
                      : Colors.grey[700]),
        ),
      ),
    );
  }

  Widget _buildTimeline() {
    final statuses     = ['PENDING', 'CONFIRMED', 'SHIPPED', 'DELIVERED'];
    final labels       = ['En attente', 'Confirmée', 'Expédiée', 'Livrée'];
    final currentIndex = currentStatus == 'CANCELLED'
        ? 0
        : statuses.indexOf(currentStatus);

    return Row(
      children: List.generate(statuses.length * 2 - 1, (i) {
        if (i.isOdd) {
          final stepIndex = i ~/ 2;
          final isDone    = currentIndex > stepIndex;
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
        final isDone    = currentIndex > stepIndex;
        final isActive  = currentIndex == stepIndex;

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
                    ? const Icon(Icons.check,
                        color: Colors.white, size: 14)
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
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: primaryDark)),
          const SizedBox(height: 14),
          ...widget.order.items.map((item) => Padding(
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
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: primaryDark)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_outlined,
                  color: primaryRed, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.order.address.firstName} ${widget.order.address.lastName}',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: primaryDark),
                    ),
                    const SizedBox(height: 2),
                    Text(widget.order.address.address,
                        style: const TextStyle(
                            fontSize: 13, color: Colors.grey)),
                    Text(
                      '${widget.order.address.postalCode} ${widget.order.address.city}',
                      style: const TextStyle(
                          fontSize: 13, color: Colors.grey),
                    ),
                    if (widget.order.address.phone != null &&
                        widget.order.address.phone!.isNotEmpty)
                      Text(widget.order.address.phone!,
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

  Widget _buildPaymentCard() {
    final method   = widget.order.paymentMethod;
    final pmStatus = widget.order.paymentStatus;
    final pColor   = paymentStatusColor(pmStatus);
    final pBg      = paymentStatusBg(pmStatus);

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
          const Text('Paiement',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: primaryDark)),
          const SizedBox(height: 14),

          Row(
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF1F8),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(paymentMethodIcon(method),
                    color: primaryDark, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Méthode',
                        style: TextStyle(
                            fontSize: 11, color: Colors.grey)),
                    Text(paymentMethodLabel(method),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: primaryDark)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: pBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  paymentStatusLabel(pmStatus),
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: pColor),
                ),
              ),
            ],
          ),

          // Message COD
          if (method == 'cod') ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E7),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: const Color(0xFFBA7517).withOpacity(0.3)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.info_outline,
                      color: Color(0xFFBA7517), size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Le client paiera en espèces à la réception.',
                      style: TextStyle(
                          fontSize: 12, color: Color(0xFFBA7517)),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Message PayPal simulé
          if (method == 'paypal') ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F1FB),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: const Color(0xFF185FA5).withOpacity(0.3)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.info_outline,
                      color: Color(0xFF185FA5), size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Paiement PayPal simulé — Sandbox V2.',
                      style: TextStyle(
                          fontSize: 12, color: Color(0xFF185FA5)),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Message Stripe simulé
          if (method == 'card') ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E7),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: const Color(0xFFBA7517).withOpacity(0.3)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.construction_outlined,
                      color: Color(0xFFBA7517), size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Paiement Stripe simulé — intégration réelle prévue en V2.',
                      style: TextStyle(
                          fontSize: 12, color: Color(0xFFBA7517)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTotalCard() {
    final totalTVA = widget.order.total * 0.20 / 1.20;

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
              '${(widget.order.total - widget.order.shippingCost).toStringAsFixed(2)} €'),
          const SizedBox(height: 8),
          _buildRow('Livraison',
              '${widget.order.shippingCost.toStringAsFixed(2)} €'),
          const Divider(height: 20, thickness: 0.5),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total TTC',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: primaryDark)),
              Text('${widget.order.total.toStringAsFixed(2)} €',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: primaryRed)),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'dont TVA 20% : ${totalTVA.toStringAsFixed(2)} €',
              style: const TextStyle(
                  fontSize: 11,
                  color: Colors.grey,
                  fontStyle: FontStyle.italic),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 13, color: Colors.grey)),
        Text(value,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: primaryDark)),
      ],
    );
  }
}