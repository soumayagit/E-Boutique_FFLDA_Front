import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_boutique_front/core/widgets/main_layout.dart';
import '../../cart/controllers/cart_controller.dart';

const String kWishlistApiUrl = 'http://localhost:3000/api/v1';

// ── Modèle ────────────────────────────────────────────────────────────────────

class WishlistItem {
  final String  id;
  final String  productId;
  final String  productName;
  final String? category;
  final double  price;
  final String? imageUrl;
  final int     stock;

  WishlistItem({
    required this.id,
    required this.productId,
    required this.productName,
    this.category,
    required this.price,
    this.imageUrl,
    required this.stock,
  });

  factory WishlistItem.fromJson(Map<String, dynamic> json) {
    final product = json['product'] as Map<String, dynamic>;
    return WishlistItem(
      id:          json['id'],
      productId:   product['id'],
      productName: product['name'],
      category:    product['category'],
      price:       double.parse(product['price'].toString()),
      imageUrl:    product['imageUrl'],
      stock:       product['stock'] ?? 0,
    );
  }
}

// ── Controller ────────────────────────────────────────────────────────────────

class WishlistController extends GetxController {
  final items     = <WishlistItem>[].obs;
  final isLoading = false.obs;
  final error     = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadWishlist();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  Future<Map<String, String>> _headers() async {
    final token = await _getToken();
    return {
      'Content-Type':  'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<void> loadWishlist() async {
    isLoading.value = true;
    error.value     = '';
    try {
      final response = await http.get(
        Uri.parse('$kWishlistApiUrl/wishlist'),
        headers: await _headers(),
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        items.assignAll(
            data.map((j) => WishlistItem.fromJson(j)).toList());
      } else {
        error.value = 'Impossible de charger les favoris';
      }
    } catch (e) {
      error.value = 'Erreur de connexion';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> removeFromWishlist(String productId) async {
    try {
      final response = await http.delete(
        Uri.parse('$kWishlistApiUrl/wishlist/$productId'),
        headers: await _headers(),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        items.removeWhere((i) => i.productId == productId);
        Get.snackbar(
          'Favoris', 'Retiré des favoris',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF0D1B3E),
          colorText:       Colors.white,
          margin:          const EdgeInsets.all(16),
          duration:        const Duration(seconds: 2),
        );
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Impossible de retirer',
          snackPosition: SnackPosition.BOTTOM,
          margin:        const EdgeInsets.all(16));
    }
  }

  Future<void> addToCart(String productId) async {
    try {
      final response = await http.post(
        Uri.parse('$kWishlistApiUrl/cart/items'),
        headers: await _headers(),
        body:    jsonEncode({'productId': productId, 'quantity': 1}),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (Get.isRegistered<CartController>()) {
          await Get.find<CartController>().loadCart();
        }
        Get.snackbar(
          'Panier', 'Article ajouté au panier',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1D9E75),
          colorText:       Colors.white,
          margin:          const EdgeInsets.all(16),
          duration:        const Duration(seconds: 2),
        );
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Impossible d\'ajouter au panier',
          snackPosition: SnackPosition.BOTTOM,
          margin:        const EdgeInsets.all(16));
    }
  }

  Future<void> addAllToCart() async {
    int success = 0;
    final itemsToAdd = items.where((i) => i.stock > 0).toList();

    for (final item in itemsToAdd) {
      try {
        final response = await http.post(
          Uri.parse('$kWishlistApiUrl/cart/items'),
          headers: await _headers(),
          body:    jsonEncode({'productId': item.productId, 'quantity': 1}),
        );
        if (response.statusCode == 200 || response.statusCode == 201) {
          success++;
        }
      } catch (_) {}
    }

    if (success > 0) {
      if (Get.isRegistered<CartController>()) {
        await Get.find<CartController>().loadCart();
      }
      Get.snackbar(
        'Panier',
        '$success article${success > 1 ? 's' : ''} ajouté${success > 1 ? 's' : ''} au panier ✅',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1D9E75),
        colorText:       Colors.white,
        margin:          const EdgeInsets.all(16),
        duration:        const Duration(seconds: 3),
      );
    }
  }
}

// ── Page ─────────────────────────────────────────────────────────────────────

class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  static const Color primaryDark  = Color(0xFF0D1B3E);
  static const Color primaryRed   = Color(0xFFE30613);
  static const Color primaryGreen = Color(0xFF1D9E75);

  late final WishlistController controller;

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<CartController>()) {
      Get.put(CartController(), permanent: true);
    }
    controller = Get.put(WishlistController(), permanent: false);
  }

  @override
  void dispose() {
    Get.delete<WishlistController>(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      title: 'Mes favoris',
      child: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
              child: CircularProgressIndicator(color: primaryDark));
        }
        if (controller.error.value.isNotEmpty) return _buildError();
        if (controller.items.isEmpty) return _buildEmpty();
        return _buildList();
      }),
    );
  }

  Widget _buildList() {
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: controller.loadWishlist,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 8),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Obx(() => Column(
                      children: controller.items
                          .map((item) => _buildWishlistCard(item))
                          .toList(),
                    )),
                  ),
                ),
              ),
            ),
          ),
        ),
        _buildFooter(),
      ],
    );
  }

  Widget _buildWishlistCard(WishlistItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(12),
        border:       Border.all(color: const Color(0xFFF0F0F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: item.imageUrl != null
                  ? Image.network(
                      item.imageUrl!,
                      width: 72, height: 72,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _imagePlaceholder(),
                    )
                  : _imagePlaceholder(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.productName,
                                style: const TextStyle(
                                    fontSize:   13,
                                    fontWeight: FontWeight.w600,
                                    color:      primaryDark),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis),
                            if (item.category != null)
                              Text(item.category!,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color:    Colors.grey)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () =>
                            controller.removeFromWishlist(item.productId),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color:        const Color(0xFFFCEBEB),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.favorite,
                              color: primaryRed, size: 18),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        '${item.price.toStringAsFixed(2)} €',
                        style: const TextStyle(
                            fontSize:   16,
                            fontWeight: FontWeight.w700,
                            color:      primaryRed),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () =>
                            controller.removeFromWishlist(item.productId),
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            border: Border.all(
                                color: const Color(0xFFE0E0E0)),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.delete_outline,
                              color: Colors.grey, size: 16),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: item.stock > 0
                            ? () => controller.addToCart(item.productId)
                            : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: item.stock > 0
                                ? primaryDark
                                : Colors.grey,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.shopping_cart_outlined,
                                  color: Colors.white, size: 14),
                              const SizedBox(width: 6),
                              Text(
                                item.stock > 0
                                    ? 'Ajouter au panier'
                                    : 'Rupture de stock',
                                style: const TextStyle(
                                    color:      Colors.white,
                                    fontSize:   12,
                                    fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: 72, height: 72,
      decoration: BoxDecoration(
        color:        const Color(0xFFEEF1F8),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.shopping_bag_outlined,
          color: Colors.grey, size: 28),
    );
  }

  Widget _buildFooter() {
    return Container(
      decoration: const BoxDecoration(
        color:  Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width:  double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side:  const BorderSide(color: Color(0xFF0D1B3E)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: controller.addAllToCart,
                icon: const Icon(Icons.shopping_cart_outlined,
                    color: Color(0xFF0D1B3E), size: 18),
                label: const Text('Tout ajouter au panier',
                    style: TextStyle(
                        color:      Color(0xFF0D1B3E),
                        fontSize:   14,
                        fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_outline, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text('Aucun favori',
              style: TextStyle(
                  fontSize:   18,
                  fontWeight: FontWeight.w600,
                  color:      Colors.grey)),
          const SizedBox(height: 8),
          Text(
            'Ajoutez des produits à vos favoris\ndepuis le catalogue',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey[400]),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Get.offAllNamed('/catalogue'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryDark,
              padding: const EdgeInsets.symmetric(
                  horizontal: 32, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.shopping_bag_outlined,
                color: Colors.white, size: 18),
            label: const Text('Voir le catalogue',
                style: TextStyle(
                    color:      Colors.white,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.grey, size: 48),
          const SizedBox(height: 12),
          Text(controller.error.value,
              style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: controller.loadWishlist,
            style: ElevatedButton.styleFrom(backgroundColor: primaryDark),
            child: const Text('Réessayer',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}