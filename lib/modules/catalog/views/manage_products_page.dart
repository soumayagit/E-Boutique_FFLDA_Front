import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_boutique_front/core/widgets/main_layout.dart';
import '../models/product_model.dart';
import '../../users/controllers/user_controller.dart';

const String kManageProductsApiUrl = 'https://boutique-fflda.fr/api/v1';

// ── Controller ────────────────────────────────────────────────────────────────

class ManageProductsController extends GetxController {
  final products    = <ProductModel>[].obs;
  final isLoading   = false.obs;
  final error       = ''.obs;
  final searchQuery = ''.obs;
  final selectedCategory = 'Toutes catégories'.obs;
  final selectedStatus   = 'Tous les statuts'.obs;

  @override
  void onInit() {
    super.onInit();
    fetchProducts();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  Future<void> fetchProducts() async {
    isLoading.value = true;
    error.value     = '';
    try {
      final response = await http.get(
        Uri.parse('$kManageProductsApiUrl/products'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        products.assignAll(
            data.map((j) => ProductModel.fromJson(j)).toList());
      } else {
        error.value = 'Impossible de charger les produits';
      }
    } catch (e) {
      error.value = 'Erreur de connexion';
    } finally {
      isLoading.value = false;
    }
  }

  // ── Met à jour le stock d'un produit ──────────────────────────────
  Future<bool> updateStock(String productId, int newStock) async {
    try {
      final token    = await _getToken();
     final response = await http.put(
  Uri.parse('$kManageProductsApiUrl/products/$productId'),
  headers: {
    'Content-Type':  'application/json',
    'Authorization': 'Bearer $token',
  },
  body: jsonEncode({'stock': newStock}),
);
      if (response.statusCode == 401) {
        await UserController.handleUnauthorized();
        return false;
      }
      if (response.statusCode == 200) {
        // ── Recharge la liste complète plutôt que de muter en place ──
        await fetchProducts();
        Get.snackbar(
          'Stock mis à jour', 'Le stock a été modifié',
          backgroundColor: const Color(0xFF1D9E75),
          colorText:       Colors.white,
          snackPosition:   SnackPosition.TOP,
          margin:          const EdgeInsets.all(16),
          duration:        const Duration(seconds: 2),
        );
        return true;
      } else {
        Get.snackbar('Erreur', 'Impossible de modifier le stock',
            backgroundColor: const Color(0xFFE30613),
            colorText:       Colors.white,
            snackPosition:   SnackPosition.TOP,
            margin:          const EdgeInsets.all(16));
        return false;
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Erreur de connexion',
          snackPosition: SnackPosition.TOP,
          margin:        const EdgeInsets.all(16));
      return false;
    }
  }

  // ── Supprime un produit ──────────────────────────────────────────
  Future<void> deleteProduct(String productId) async {
    try {
      final token = await _getToken();
      final response = await http.delete(
        Uri.parse('$kManageProductsApiUrl/products/$productId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 401) {
        await UserController.handleUnauthorized();
        return;
      }

      if (response.statusCode == 200 || response.statusCode == 204) {
        await fetchProducts();
        Get.snackbar(
          'Produit supprimé', 'Le produit a été retiré du catalogue',
          backgroundColor: const Color(0xFF1D9E75),
          colorText:       Colors.white,
          snackPosition:   SnackPosition.TOP,
          margin:          const EdgeInsets.all(16),
          duration:        const Duration(seconds: 2),
        );
      } else {
        Get.snackbar('Erreur', 'Impossible de supprimer le produit',
            backgroundColor: const Color(0xFFE30613),
            colorText:       Colors.white,
            snackPosition:   SnackPosition.TOP,
            margin:          const EdgeInsets.all(16));
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Erreur de connexion',
          snackPosition: SnackPosition.TOP,
          margin:        const EdgeInsets.all(16));
    }
  }

  // ── Liste filtrée ─────────────────────────────────────────────────
  List<ProductModel> get filteredProducts {
    return products.where((p) {
      final name = p.name ?? '';
      final matchesSearch = searchQuery.value.isEmpty ||
          name.toLowerCase().contains(searchQuery.value.toLowerCase());
      final category = p.categoryName ?? '';
      final matchesCategory = selectedCategory.value == 'Toutes catégories' ||
          category == selectedCategory.value;
      final stock  = p.stock ?? 0;
      final status = _statusFor(stock);
      final matchesStatus = selectedStatus.value == 'Tous les statuts' ||
          selectedStatus.value == status;
      return matchesSearch && matchesCategory && matchesStatus;
    }).toList();
  }

  String _statusFor(int stock) {
    if (stock == 0) return 'Rupture';
    if (stock <= 5)  return 'Stock faible';
    return 'En stock';
  }

  // ── Stats ─────────────────────────────────────────────────────────
  int get totalCount    => products.length;
  int get lowStockCount =>
      products.where((p) => (p.stock ?? 0) > 0 && (p.stock ?? 0) <= 5).length;
  int get outOfStockCount =>
      products.where((p) => (p.stock ?? 0) == 0).length;
  double get totalValue => products.fold(
      0.0, (sum, p) => sum + ((p.price ?? 0) * (p.stock ?? 0)));

  List<String> get categories => [
        'Toutes catégories',
        ...products
            .map((p) => p.categoryName ?? '')
            .toSet()
            .where((c) => c.isNotEmpty),
      ];
}

// ── Helpers statut ────────────────────────────────────────────────────────────

Map<String, Color> _statusColors(int stock) {
  if (stock == 0) {
    return {'bg': const Color(0xFFFCEBEB), 'text': const Color(0xFFA32D2D)};
  }
  if (stock <= 5) {
    return {'bg': const Color(0xFFFFF8E7), 'text': const Color(0xFF854F0B)};
  }
  return {'bg': const Color(0xFFE1F5EE), 'text': const Color(0xFF085041)};
}

String _statusLabel(int stock) {
  if (stock == 0) return 'Rupture';
  if (stock <= 5)  return 'Stock faible';
  return 'En stock';
}

// ── Page ─────────────────────────────────────────────────────────────────────

class ManageProductsPage extends StatelessWidget {
  const ManageProductsPage({super.key});

  static const Color primaryDark = Color(0xFF0D1B3E);
  static const Color primaryRed  = Color(0xFFE30613);

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<ManageProductsController>()
        ? Get.find<ManageProductsController>()
        : Get.put(ManageProductsController());

    // ── Recharge toujours la liste à l'affichage de la page ──
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchProducts();
    });

    return MainLayout(
      title: 'Gestion des stocks',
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
                const Icon(Icons.error_outline, color: Colors.grey, size: 48),
                const SizedBox(height: 12),
                Text(controller.error.value,
                    style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: controller.fetchProducts,
                  style: ElevatedButton.styleFrom(backgroundColor: primaryDark),
                  child: const Text('Réessayer',
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Gestion des stocks',
                          style: TextStyle(
                              fontSize:   18,
                              fontWeight: FontWeight.w700,
                              color:      primaryDark)),
                      ElevatedButton.icon(
                        onPressed: () => Get.toNamed('/admin/products/add'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryDark,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.add,
                            color: Colors.white, size: 16),
                        label: const Text('Ajouter un produit',
                            style: TextStyle(
                                color: Colors.white, fontSize: 15)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildStats(controller),
                  const SizedBox(height: 16),
                  _buildFilters(controller),
                  const SizedBox(height: 16),
                  _buildTable(controller),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildStats(ManageProductsController controller) {
    return LayoutBuilder(builder: (context, constraints) {
      final crossAxis = constraints.maxWidth < 600 ? 2 : 4;
      return GridView.count(
        crossAxisCount: crossAxis,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 12,
        mainAxisSpacing:  12,
        childAspectRatio: 1.7,
        children: [
          _buildStatCard('${controller.totalCount}', 'Total produits',
              const Color(0xFFEEF1F8), primaryDark),
          _buildStatCard('${controller.lowStockCount}', 'Stock faible',
              const Color(0xFFFFF8E7), const Color(0xFF854F0B)),
          _buildStatCard('${controller.outOfStockCount}', 'Rupture de stock',
              const Color(0xFFFCEBEB), const Color(0xFFA32D2D)),
          _buildStatCard(
              '${controller.totalValue.toStringAsFixed(0)} €',
              'Valeur du stock',
              const Color(0xFFE1F5EE), const Color(0xFF085041)),
        ],
      );
    });
  }

  Widget _buildStatCard(
      String value, String label, Color bg, Color textColor) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, color: textColor)),
          const SizedBox(height: 3),
          Text(label,
              style: TextStyle(fontSize: 15, color: textColor.withOpacity(0.75))),
        ],
      ),
    );
  }

  Widget _buildFilters(ManageProductsController controller) {
    return Obx(() => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        SizedBox(
          width: 260,
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color:        const Color(0xFFF8F9FA),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE0E0E0)),
            ),
            child: Row(
              children: [
                Icon(Icons.search, color: Colors.grey[400], size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    onChanged: (v) => controller.searchQuery.value = v,
                    decoration: InputDecoration(
                      hintText: 'Rechercher un produit...',
                      hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(
          width: 190,
          child: _buildDropdown(
            value: controller.selectedCategory.value,
            items: controller.categories,
            onChanged: (v) => controller.selectedCategory.value = v!,
          ),
        ),
        SizedBox(
          width: 160,
          child: _buildDropdown(
            value: controller.selectedStatus.value,
            items: const ['Tous les statuts', 'En stock', 'Stock faible', 'Rupture'],
            onChanged: (v) => controller.selectedStatus.value = v!,
          ),
        ),
      ],
    ));
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    final safeItems = items.isEmpty ? ['—'] : items;
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color:        const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: safeItems.contains(value) ? value : safeItems.first,
          isExpanded: true,
          style: const TextStyle(fontSize: 15, color: primaryDark),
          items: safeItems
              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildTable(ManageProductsController controller) {
    return Obx(() {
      final list = controller.filteredProducts;
      if (list.isEmpty) {
        return Container(
          padding: const EdgeInsets.all(32),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color:        Colors.white,
            borderRadius: BorderRadius.circular(14),
            border:       Border.all(color: const Color(0xFFF0F0F0)),
          ),
          child: const Text('Aucun produit ne correspond à ces filtres',
              style: TextStyle(color: Colors.grey)),
        );
      }
      return Container(
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(14),
          border:       Border.all(color: const Color(0xFFF0F0F0)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: const BoxDecoration(
                color: Color(0xFFF8F9FA),
                borderRadius: BorderRadius.only(
                  topLeft:  Radius.circular(14),
                  topRight: Radius.circular(14),
                ),
              ),
              child: Row(
                children: const [
                  Expanded(flex: 4, child: Text('Produit',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600, color: Colors.grey))),
                  Expanded(flex: 3, child: Text('Catégorie',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600, color: Colors.grey))),
                  Expanded(flex: 2, child: Center(child: Text('Stock',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600, color: Colors.grey)))),
                  Expanded(flex: 2, child: Text('Statut',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600, color: Colors.grey))),
                  SizedBox(width: 90),
                ],
              ),
            ),
            ...list.map((p) => _buildRow(controller, p)),
          ],
        ),
      );
    });
  }

  Widget _buildRow(ManageProductsController controller, ProductModel p) {
    final stock  = p.stock ?? 0;
    final colors = _statusColors(stock);
    final label  = _statusLabel(stock);
    final ctrl   = TextEditingController(text: '$stock');
    final id     = p.id ?? '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name ?? 'Sans nom',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600, color: primaryDark),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('${(p.price ?? 0).toStringAsFixed(2)} €',
                    style: const TextStyle(fontSize: 15, color: Colors.grey)),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(p.categoryName ?? '—',
                style: const TextStyle(fontSize: 14, color: Colors.grey)),
          ),
          Expanded(
            flex: 2,
            child: Center(
              child: SizedBox(
                width: 64,
                child: TextField(
                  controller: ctrl,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 15, color: primaryDark),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    filled: true,
                    fillColor: const Color(0xFFF8F9FA),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                    ),
                  ),
                  onSubmitted: (v) {
                    if (id.isEmpty) return;
                    final newStock = int.tryParse(v);
                    if (newStock != null && newStock >= 0) {
                      controller.updateStock(id, newStock);
                    }
                  },
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color:        colors['bg'],
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600, color: colors['text'])),
            ),
          ),
          SizedBox(
            width: 90,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.check_circle_outline,
                      size: 20, color: Color(0xFF1D9E75)),
                  tooltip: 'Valider le stock',
                  onPressed: () {
                    if (id.isEmpty) return;
                    final newStock = int.tryParse(ctrl.text);
                    if (newStock != null && newStock >= 0) {
                      controller.updateStock(id, newStock);
                    }
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      size: 20, color: primaryRed),
                  tooltip: 'Supprimer le produit',
                  onPressed: () {
                    if (id.isEmpty) return;
                    _confirmDelete(controller, id, p.name ?? 'ce produit');
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(ManageProductsController controller, String productId,
      String productName) {
    Get.dialog(AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      title: const Text('Supprimer le produit',
          style: TextStyle(
              color: primaryDark, fontSize: 16, fontWeight: FontWeight.w700)),
      content: Text(
          'Voulez-vous vraiment supprimer "$productName" ? Cette action est irréversible.',
          style: const TextStyle(fontSize: 13)),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: () async {
            Get.back();
            await controller.deleteProduct(productId);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryRed,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: const Text('Supprimer',
              style: TextStyle(color: Colors.white, fontSize: 13)),
        ),
      ],
    ));
  }
}