import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../controllers/product_controller.dart';
import '../models/product_model.dart';
import 'product_detail_page.dart';

class ProductsPage extends StatelessWidget {
  const ProductsPage({Key? key}) : super(key: key);

  static const Color primaryDark = Color(0xFF0D1B3E);
  static const Color primaryRed  = Color(0xFFE30613);

  @override
  Widget build(BuildContext context) {
    final controller     = Get.find<ProductController>();
    final w              = MediaQuery.of(context).size.width;
    final crossAxisCount = w < 600 ? 2 : w < 1024 ? 3 : 4;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(controller),
            _buildSearchBar(controller),
            _buildFilters(controller),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(
                    child: CircularProgressIndicator(color: primaryRed),
                  );
                }
                if (controller.error.value.isNotEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 48, color: Colors.grey),
                        const SizedBox(height: 12),
                        Text(controller.error.value,
                            style: const TextStyle(color: Colors.grey)),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: primaryRed),
                          onPressed: () => controller.fetchProducts(
                              categoryId:
                                  controller.category.value?.id),
                          child: const Text('Réessayer',
                              style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );
                }
                if (controller.products.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inventory_2_outlined,
                            size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('Aucun produit disponible',
                            style: TextStyle(
                                color: Colors.grey, fontSize: 16)),
                      ],
                    ),
                  );
                }
                return SingleChildScrollView(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            crossAxisSpacing: 12,
                            mainAxisSpacing:  12,
                            childAspectRatio: 0.72,
                          ),
                          itemCount: controller.filteredProducts.length,
                          itemBuilder: (context, index) =>
                              _buildProductCard(
                                  controller.filteredProducts[index]),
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
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildAppBar(ProductController controller) {
    return Container(
      color: primaryDark,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: const Icon(Icons.arrow_back,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Obx(() => Text(
                  controller.category.value?.name ?? 'Produits',
                  style: const TextStyle(
                    color:      Colors.white,
                    fontSize:   17,
                    fontWeight: FontWeight.w700,
                  ),
                )),
          ),
          GestureDetector(
            onTap: () => Get.toNamed('/cart'),
            child: const Icon(Icons.shopping_cart_outlined,
                color: Colors.white, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(ProductController controller) {
    return Container(
      margin:  const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(12),
        border:       Border.all(color: const Color(0xFFE8E8E8)),
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: Colors.grey[400], size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText:        'Rechercher un produit...',
                hintStyle:       TextStyle(color: Colors.grey[400], fontSize: 14),
                border:          InputBorder.none,
                isDense:         true,
                contentPadding:  EdgeInsets.zero,
              ),
              onChanged: (value) => controller.fetchProducts(
                categoryId: controller.category.value?.id,
                search:     value,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(ProductController controller) {
    final filters = ['Tous', 'Prix croissant', 'Nouveautés', 'En stock'];
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: filters.map((f) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Obx(() {
              final isActive = controller.activeFilter.value == f;
              return GestureDetector(
                onTap: () => controller.setFilter(f),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color:        isActive ? primaryDark : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isActive ? primaryDark : const Color(0xFFE0E0E0),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      f,
                      style: TextStyle(
                        fontSize:   12,
                        fontWeight: FontWeight.w500,
                        color:      isActive ? Colors.white : primaryDark,
                      ),
                    ),
                  ),
                ),
              );
            }),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStars(double rating, {double size = 13}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        IconData icon;
        if (rating >= i + 1) {
          icon = Icons.star;
        } else if (rating > i) {
          icon = Icons.star_half;
        } else {
          icon = Icons.star_border;
        }
        return Icon(icon, color: Colors.amber, size: size);
      }),
    );
  }

  Widget _buildProductCard(ProductModel product) {
    final double rating      = product.averageRating;
    final int    reviewCount = product.reviewCount;

    return GestureDetector(
      onTap: () => Get.to(() => ProductDetailPage(product: product)),
      child: Container(
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(14),
          border:       Border.all(color: const Color(0xFFF0F0F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  width:  double.infinity,
                  height: 130,
                  decoration: const BoxDecoration(
                    color:        Color(0xFFEEF1F8),
                    borderRadius: BorderRadius.only(
                      topLeft:  Radius.circular(14),
                      topRight: Radius.circular(14),
                    ),
                  ),
                  child: product.imageUrl != null
                      ? ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft:  Radius.circular(14),
                            topRight: Radius.circular(14),
                          ),
                          child: Image.network(
                            product.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.inventory_2_outlined,
                              color: primaryDark,
                              size:  40,
                            ),
                          ),
                        )
                      : const Center(
                          child: Icon(Icons.inventory_2_outlined,
                              color: primaryDark, size: 40),
                        ),
                ),

                // Badge stock limité
                if (product.stock < 5)
                  Positioned(
                    top: 8, left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color:        primaryRed,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text('Stock limité',
                          style: TextStyle(
                              color:      Colors.white,
                              fontSize:   9,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),

                // Bouton favori ❤
                Positioned(
                  top: 8, right: 8,
                  child: _WishlistButton(productId: product.id),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Text(
                product.name,
                style: const TextStyle(
                  fontSize:   13,
                  fontWeight: FontWeight.w600,
                  color:      primaryDark,
                ),
                maxLines:  2,
                overflow:  TextOverflow.ellipsis,
              ),
            ),

            // Étoiles + avis
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              child: Row(
                children: [
                  _buildStars(rating),
                  const SizedBox(width: 4),
                  Text(
                    '($reviewCount)',
                    style: const TextStyle(
                        fontSize: 10, color: Colors.grey),
                  ),
                ],
              ),
            ),

            const Spacer(),

            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${product.price.toStringAsFixed(2)} €',
                    style: const TextStyle(
                      fontSize:   15,
                      fontWeight: FontWeight.w700,
                      color:      primaryRed,
                    ),
                  ),

                  // Bouton ajouter au panier
                  GestureDetector(
                    onTap: () async {
                      final prefs = await SharedPreferences.getInstance();
                      final token = prefs.getString('access_token');
                      if (token == null) {
                        Get.snackbar(
                          'Connexion requise',
                          'Connectez-vous pour ajouter au panier',
                          snackPosition: SnackPosition.BOTTOM,
                          margin: const EdgeInsets.all(16),
                        );
                        return;
                      }
                      final response = await http.post(
                        Uri.parse(
                            'http://localhost:3000/api/v1/cart/items'),
                        headers: {
                          'Content-Type':  'application/json',
                          'Authorization': 'Bearer $token',
                        },
                        body: jsonEncode({
                          'productId': product.id,
                          'quantity':  1,
                        }),
                      );
                      if (response.statusCode == 200 ||
                          response.statusCode == 201) {
                        Get.snackbar(
                          'Panier', 'Article ajouté au panier',
                          snackPosition:   SnackPosition.BOTTOM,
                          backgroundColor: const Color(0xFF1D9E75),
                          colorText:       Colors.white,
                          margin:          const EdgeInsets.all(16),
                          duration:        const Duration(seconds: 2),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color:        primaryDark,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.add,
                              color: Colors.white, size: 12),
                          SizedBox(width: 4),
                          Text('Ajouter',
                              style: TextStyle(
                                  color:      Colors.white,
                                  fontSize:   10,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: primaryDark,
        borderRadius: BorderRadius.only(
          topLeft:  Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.home_outlined, 'Accueil', false,
              () => Get.offAllNamed('/home')),
          _navItem(Icons.category_outlined, 'Catalogue', true, () {}),
          _navItem(Icons.shopping_cart_outlined, 'Panier', false,
              () => Get.toNamed('/cart')),
          _navItem(Icons.favorite_outline, 'Favoris', false,
              () => Get.toNamed('/wishlist')), // ← ajout
          _navItem(Icons.person_outline, 'Profil', false,
              () => Get.toNamed('/profile')),
        ],
      ),
    );
  }

  Widget _navItem(
      IconData icon, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              color: active ? primaryRed : Colors.white, size: 22),
          const SizedBox(height: 3),
          Text(label,
              style: TextStyle(
                  color:    active ? primaryRed : Colors.white,
                  fontSize: 10)),
        ],
      ),
    );
  }
}

// ── Bouton favori stateful ────────────────────────────────────────────────────

class _WishlistButton extends StatefulWidget {
  final String productId;
  const _WishlistButton({required this.productId});

  @override
  State<_WishlistButton> createState() => _WishlistButtonState();
}

class _WishlistButtonState extends State<_WishlistButton> {
  bool _isFav   = false;
  bool _loading = false;

  static const String _apiUrl    = 'http://localhost:3000/api/v1';
  static const Color  primaryRed = Color(0xFFE30613);

  @override
  void initState() {
    super.initState();
    _checkWishlist();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  Future<void> _checkWishlist() async {
    try {
      final token = await _getToken();
      if (token == null) return;
      final response = await http.get(
        Uri.parse('$_apiUrl/wishlist/${widget.productId}/check'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        setState(() => _isFav = response.body == 'true');
      }
    } catch (_) {}
  }

  Future<void> _toggleWishlist() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final token = await _getToken();
      if (token == null) {
        Get.snackbar(
          'Connexion requise',
          'Connectez-vous pour ajouter aux favoris',
          snackPosition: SnackPosition.BOTTOM,
          margin:        const EdgeInsets.all(16),
        );
        return;
      }

      if (_isFav) {
        await http.delete(
          Uri.parse('$_apiUrl/wishlist/${widget.productId}'),
          headers: {
            'Content-Type':  'application/json',
            'Authorization': 'Bearer $token',
          },
        );
        setState(() => _isFav = false);
        Get.snackbar(
          'Favoris', 'Retiré des favoris',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF0D1B3E),
          colorText:       Colors.white,
          margin:          const EdgeInsets.all(16),
          duration:        const Duration(seconds: 2),
        );
      } else {
        await http.post(
          Uri.parse('$_apiUrl/wishlist/${widget.productId}'),
          headers: {
            'Content-Type':  'application/json',
            'Authorization': 'Bearer $token',
          },
        );
        setState(() => _isFav = true);
        Get.snackbar(
          'Favoris', 'Ajouté aux favoris',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: primaryRed,
          colorText:       Colors.white,
          margin:          const EdgeInsets.all(16),
          duration:        const Duration(seconds: 2),
        );
      }
    } catch (_) {
      Get.snackbar('Erreur', 'Impossible de modifier les favoris',
          snackPosition: SnackPosition.BOTTOM,
          margin:        const EdgeInsets.all(16));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggleWishlist,
      child: Container(
        width:  30,
        height: 30,
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(50),
          border: Border.all(
            color: _isFav ? primaryRed : Colors.transparent,
          ),
        ),
        child: _loading
            ? const Padding(
                padding: EdgeInsets.all(6),
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: primaryRed),
              )
            : Icon(
                _isFav ? Icons.favorite : Icons.favorite_outline,
                color: primaryRed,
                size:  16,
              ),
      ),
    );
  }
}