import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/catalog_controller.dart';
import '../models/category_model.dart';

class CatalogPage extends StatelessWidget {
  const CatalogPage({Key? key}) : super(key: key);

  static const Color primaryDark = Color(0xFF0D1B3E);
  static const Color primaryRed = Color(0xFFE30613);

  static const List<Color> _cardColors = [
    Color(0xFFEEF1F8), Color(0xFFFDE8E8), Color(0xFFE8F5ED),
    Color(0xFFFDF3E8), Color(0xFFEEE8F5), Color(0xFFE8F3FD),
  ];

  static const List<Color> _iconColors = [
    Color(0xFF0D1B3E), Color(0xFFE30613), Color(0xFF1D9E75),
    Color(0xFFBA7517), Color(0xFF534AB7), Color(0xFF185FA5),
  ];

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CatalogController>();
    final w = MediaQuery.of(context).size.width;
    final crossAxisCount = w < 600 ? 2 : w < 1024 ? 3 : 4;
    final cardAspect = w < 600 ? 0.85 : 1.1;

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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSearchBar(controller),
                    const SizedBox(height: 12),
                    Obx(() {
                      if (controller.searchQuery.value.isNotEmpty) {
                        // ── MODE RECHERCHE ──
                        if (controller.isSearching.value) {
                          return const SizedBox(
                            height: 200,
                            child: Center(
                              child: CircularProgressIndicator(
                                  color: primaryRed),
                            ),
                          );
                        }
                        if (controller.searchResults.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 40),
                            child: Column(
                              children: [
                                Icon(Icons.search_off,
                                    size: 48, color: Colors.grey[300]),
                                const SizedBox(height: 12),
                                Text(
                                  'Aucun résultat pour "${controller.searchQuery.value}"',
                                  style:
                                      const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          );
                        }
                        return Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  '${controller.searchResults.length} résultat(s) pour "${controller.searchQuery.value}"',
                                  style: const TextStyle(
                                      color: Colors.grey, fontSize: 13),
                                ),
                              ),
                              GridView.builder(
                                shrinkWrap: true,
                                physics:
                                    const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: cardAspect,
                                ),
                                itemCount:
                                    controller.searchResults.length,
                                itemBuilder: (context, index) =>
                                    _buildSearchResultCard(
                                        controller.searchResults[index]),
                              ),
                            ],
                          ),
                        );
                      }

                      // ── MODE NORMAL (CATÉGORIES) ──
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildPromoBanner(),
                          _buildSectionHeader(),
                          if (controller.isLoading.value)
                            const SizedBox(
                              height: 200,
                              child: Center(
                                child: CircularProgressIndicator(
                                    color: primaryRed),
                              ),
                            )
                          else if (controller.error.value.isNotEmpty)
                            _buildError(controller)
                          else
                            _buildCategoriesGrid(controller.categories,
                                crossAxisCount, cardAspect),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildAppBar() {
    return Container(
      color: primaryDark,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.offAllNamed('/home'),
            child: const Icon(Icons.arrow_back,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text('Catalogue',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700)),
          ),
          const Icon(Icons.tune, color: Colors.white, size: 22),
        ],
      ),
    );
  }

  Widget _buildSearchBar(CatalogController controller) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8E8E8)),
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: Colors.grey[400], size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Rechercher un produit...',
                hintStyle:
                    TextStyle(color: Colors.grey[400], fontSize: 14),
                border: InputBorder.none,
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 13),
              ),
              onChanged: (value) => controller.searchProducts(value),
            ),
          ),
          Obx(() {
            if (controller.searchQuery.value.isEmpty) {
              return const SizedBox();
            }
            return GestureDetector(
              onTap: () => controller.clearSearch(),
              child: Icon(Icons.close, color: Colors.grey[400], size: 18),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPromoBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: primaryDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: primaryRed,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text('PROMO',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1)),
                ),
                const SizedBox(height: 6),
                const Text('Offres spéciales',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                const Text('-20% sur les équipements',
                    style:
                        TextStyle(color: Colors.white54, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryRed,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
            ),
            onPressed: () {},
            child: const Text('Voir plus',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: const [
          Text('Catégories',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: primaryDark)),
          Text('Tout voir',
              style: TextStyle(
                  fontSize: 12,
                  color: primaryRed,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildError(CatalogController controller) {
    return SizedBox(
      height: 200,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(controller.error.value,
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 12),
            ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: primaryRed),
              onPressed: controller.fetchCategories,
              child: const Text('Réessayer',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesGrid(List<CategoryModel> categories,
      int crossAxisCount, double cardAspect) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: cardAspect,
        ),
        itemCount: categories.length,
        itemBuilder: (context, index) => _buildCategoryCard(
          categories[index],
          _cardColors[index % _cardColors.length],
          _iconColors[index % _iconColors.length],
        ),
      ),
    );
  }

  Widget _buildCategoryCard(
      CategoryModel category, Color bgColor, Color iconColor) {
    return GestureDetector(
      onTap: () => Get.toNamed('/products', arguments: category),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF0F0F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
                child: Container(
                  width: double.infinity,
                  color: bgColor,
                  child: category.imageUrl != null
                      ? Image.network(
                          category.imageUrl!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          headers: const {'Cache-Control': 'no-cache'},
                          errorBuilder: (_, __, ___) => Center(
                            child: Icon(Icons.category_outlined,
                                color: iconColor, size: 48),
                          ),
                        )
                      : Center(
                          child: Icon(Icons.category_outlined,
                              color: iconColor, size: 48),
                        ),
                ),
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      category.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: primaryDark,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text('Explorer',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: iconColor,
                                  fontWeight: FontWeight.w600)),
                        ),
                        const Icon(Icons.chevron_right,
                            color: primaryRed, size: 18),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResultCard(dynamic product) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF0F0F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  topRight: Radius.circular(14),
                ),
                child: Container(
                  width: double.infinity,
                  color: const Color(0xFFEEF1F8),
                  child: product.imageUrl != null
                      ? Image.network(
                          product.imageUrl!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Icon(Icons.inventory_2_outlined,
                                color: primaryDark, size: 36),
                          ),
                        )
                      : const Center(
                          child: Icon(Icons.inventory_2_outlined,
                              color: primaryDark, size: 36),
                        ),
                ),
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(product.name,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: primaryDark),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${product.price.toStringAsFixed(2)} €',
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: primaryRed)),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: primaryDark,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.add,
                                  color: Colors.white, size: 11),
                              SizedBox(width: 3),
                              Text('Ajouter',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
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
          topLeft: Radius.circular(20),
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
          _navItem(
              Icons.shopping_cart_outlined, 'Panier', false, () {}),
          _navItem(Icons.favorite_outline, 'Favoris', false, () {}),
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
                  color: active ? primaryRed : Colors.white,
                  fontSize: 10)),
        ],
      ),
    );
  }
}