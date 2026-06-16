import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/app_constants.dart';
import '../../users/controllers/user_controller.dart';
import '../../catalog/controllers/catalog_controller.dart';
import '../../catalog/controllers/product_controller.dart';
import '../../catalog/models/category_model.dart';
import '../../catalog/models/product_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../cart/controllers/cart_controller.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  static const List<Color> _cardColors = [
    Color(0xFFEEF1F8), Color(0xFFFDE8E8), Color(0xFFE8F5ED),
    Color(0xFFFDF3E8), Color(0xFFEEE8F5), Color(0xFFE8F3FD),
  ];

  static const List<Color> _iconColors = [
    Color(0xFF0D1B3E), Color(0xFFE30613), Color(0xFF1D9E75),
    Color(0xFFBA7517), Color(0xFF534AB7), Color(0xFF185FA5),
  ];

  static const List<IconData> _catIcons = [
    Icons.checkroom_outlined,
    Icons.military_tech_outlined,
    Icons.shield_outlined,
    Icons.backpack_outlined,
    Icons.fitness_center_outlined,
    Icons.card_membership_outlined,
  ];

 @override
Widget build(BuildContext context) {
  final w = MediaQuery.of(context).size.width;
  final isMobile = w < 600;

  return Scaffold(
    backgroundColor: kBackground,
    body: SafeArea(
      child: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeroRow(isMobile),
                  const SizedBox(height: 24),
                  _buildCategoriesSection(isMobile),
                  const SizedBox(height: 24),
                  _buildNouveautesSection(isMobile),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          _buildBottomNav(),
        ],
      ),
    ),
  );
}
  Widget _buildHeader() {
    final userCtrl = Get.find<UserController>();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: const BoxDecoration(color: kNavy),
      child: Row(
        children: [
          FranceLutteLogo(size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Obx(() {
              final u = userCtrl.user.value;
              final name = u != null ? '${u.firstName} ${u.lastName}'.trim() : '';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('E-Boutique FFLDA',
                      style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                  if (name.isNotEmpty)
                    Text('Bonjour, $name 👋',
                        style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11)),
                ],
              );
            }),
          ),
          Row(
            children: [
              GestureDetector(
                onTap: () => Get.toNamed('/profile'),
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle, color: Colors.white24,
                    border: Border.all(color: kRed, width: 1.5),
                  ),
                  child: const Icon(Icons.person, color: Colors.white, size: 18),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _logout,
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle, color: Colors.white24,
                    border: Border.all(color: Colors.white38, width: 1.5),
                  ),
                  child: const Icon(Icons.logout, color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _logout() {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Déconnexion',
            style: TextStyle(color: kNavy, fontSize: 16, fontWeight: FontWeight.w700)),
        content: const Text('Voulez-vous vraiment vous déconnecter ?',
            style: TextStyle(fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('Annuler', style: TextStyle(color: kMuted)),
          ),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove('access_token');
              Get.offAllNamed('/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: kRed, elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Se déconnecter',
                style: TextStyle(color: Colors.white, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroRow(bool isMobile) {
    final userCtrl = Get.find<UserController>();
    if (isMobile) {
      return Column(
        children: [
          _buildHeroCard(userCtrl),
          const SizedBox(height: 14),
          const _BannerCarousel(),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 260, child: _buildHeroCard(userCtrl)),
        const SizedBox(width: 16),
        const Expanded(child: _BannerCarousel()),
      ],
    );
  }

  Widget _buildHeroCard(UserController userCtrl) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kNavyBorder, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Obx(() {
            final name = userCtrl.user.value?.firstName ?? '';
            return Text(
              name.isNotEmpty ? 'Bonjour $name 👋' : 'Bienvenue sur',
              style: TextStyle(color: kMuted, fontSize: 12),
            );
          }),
          const SizedBox(height: 6),
          const Text('E-Boutique FFLDA',
              style: TextStyle(color: kNavy, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity, height: 44,
            child: ElevatedButton(
              onPressed: () => Get.toNamed('/catalogue'),
              style: ElevatedButton.styleFrom(
                backgroundColor: kRed, elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Découvrir →',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, letterSpacing: 1)),
            ),
          ),
        ],
      ),
    );
  }

Widget _buildCategoriesSection(bool isMobile) {
  return LayoutBuilder(
    builder: (context, constraints) {
      final w = constraints.maxWidth;
      final crossAxis = w < 600 ? 2 : w < 900 ? 3 : 4;
      final itemWidth = (constraints.maxWidth - (crossAxis - 1) * 10) / crossAxis;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Catégories',
                  style: TextStyle(color: kNavy, fontSize: 15, fontWeight: FontWeight.w700)),
              GestureDetector(
                onTap: () => Get.toNamed('/catalogue'),
                child: const Text('Tout voir →',
                    style: TextStyle(color: kRed, fontSize: 12, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Builder(builder: (context) {
            final catalogCtrl = Get.find<CatalogController>();
            return Obx(() {
              if (catalogCtrl.isLoading.value) {
                return const SizedBox(
                  height: 100,
                  child: Center(child: CircularProgressIndicator(color: kRed)),
                );
              }
              final cats = catalogCtrl.categories;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: List.generate(
                  cats.length > 4 ? 4 : cats.length,
                  (index) {
                    final cat = cats[index];
                    return SizedBox(
                      width: itemWidth,
                      height: itemWidth * 1.1,
                      child: GestureDetector(
                        onTap: () => Get.toNamed('/products', arguments: cat),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: kNavyBorder, width: 0.8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 6,
                                child: ClipRRect(
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(12),
                                    topRight: Radius.circular(12),
                                  ),
                                  child: Container(
                                    width: double.infinity,
                                    color: _cardColors[index % _cardColors.length],
                                    child: cat.imageUrl != null
                                        ? Image.network(
                                            cat.imageUrl!,
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            height: double.infinity,
                                            headers: const {'Cache-Control': 'no-cache'},
                                            errorBuilder: (_, __, ___) => Center(
                                              child: Icon(
                                                _catIcons[index % _catIcons.length],
                                                color: _iconColors[index % _iconColors.length],
                                                size: 36,
                                              ),
                                            ),
                                          )
                                        : Center(
                                            child: Icon(
                                              _catIcons[index % _catIcons.length],
                                              color: _iconColors[index % _iconColors.length],
                                              size: 36,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 4,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(cat.name,
                                          style: const TextStyle(
                                              color: kNavy,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600),
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            });
          }),
        ],
      );
    },
  );
}

Widget _buildNouveautesSection(bool isMobile) {
  return LayoutBuilder(
    builder: (context, constraints) {
      final w = constraints.maxWidth;
      final crossAxis = w < 600 ? 1 : w < 900 ? 2 : 4;
      final aspect = w < 600 ? 1.2 : w < 900 ? 1.0 : 0.95;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Nouveautés',
                  style: TextStyle(color: kNavy, fontSize: 15, fontWeight: FontWeight.w700)),
              GestureDetector(
                onTap: () => Get.toNamed('/catalogue'),
                child: const Text('Tout voir →',
                    style: TextStyle(color: kRed, fontSize: 12, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FutureBuilder(
            future: _fetchLatestProducts(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 100,
                  child: Center(child: CircularProgressIndicator(color: kRed)),
                );
              }
              if (!snapshot.hasData || (snapshot.data as List).isEmpty) {
                return const SizedBox.shrink();
              }
              final products = snapshot.data as List<ProductModel>;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxis,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: aspect,
                ),
                itemCount: products.length,
                itemBuilder: (context, index) =>
                    _buildProductCard(products[index], index),
              );
            },
          ),
        ],
      );
    },
  );
}

  Future<List<ProductModel>> _fetchLatestProducts() async {
    try {
      final response = await Future.any([
        _getLatestProducts(),
        Future.delayed(const Duration(seconds: 5),
            () => <ProductModel>[]),
      ]);
      return response;
    } catch (e) {
      return [];
    }
  }

  Future<List<ProductModel>> _getLatestProducts() async {

    final response = await http.get(
      Uri.parse('http://localhost:3000/api/v1/products/latest?limit=4'),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => ProductModel.fromJson(json)).toList();
    }
    return [];
  }

  Widget _buildProductCard(ProductModel product, int index) {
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
            flex: 5,
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(14),
                    topRight: Radius.circular(14),
                  ),
                  child: Container(
                    width: double.infinity,
                    color: _cardColors[index % _cardColors.length],
                    child: product.imageUrl != null
                        ? Image.network(
                            product.imageUrl!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            errorBuilder: (_, __, ___) => Center(
                              child: Icon(Icons.inventory_2_outlined,
                                  color: _iconColors[index % _iconColors.length],
                                  size: 36),
                            ),
                          )
                        : Center(
                            child: Icon(Icons.inventory_2_outlined,
                                color: _iconColors[index % _iconColors.length],
                                size: 36),
                          ),
                  ),
                ),
                Positioned(
                  top: 8, right: 8,
                  child: Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: const Icon(Icons.favorite_outline, color: kRed, size: 16),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(product.name,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600, color: kNavy),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${product.price.toStringAsFixed(2)} €',
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700, color: kRed)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: kNavy,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.add, color: Colors.white, size: 11),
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

  Widget _buildQuickActions(bool isMobile) {
    final crossAxis = isMobile ? 2 : 4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Accès rapide',
            style: TextStyle(color: kNavy, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: crossAxis,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: isMobile ? 4.2 : 3.5,
          children: [
            _buildActionCard(Icons.shopping_bag_outlined, 'Catalogue',
                () => Get.toNamed('/catalogue')),
            _buildActionCard(Icons.shopping_cart_outlined, 'Panier', () {}),
            _buildActionCard(Icons.history, 'Commandes', () {}),
            _buildActionCard(Icons.favorite_outline, 'Favoris', () {}),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: kNavyBorder, width: 0.8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: kNavy, size: 22),
            const SizedBox(width: 8),
            Text(label,
                style: const TextStyle(
                    color: kNavy, fontSize: 13, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

Widget _buildBottomNav() {
  return Container(
    decoration: const BoxDecoration(
      color: kNavy,
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(20),
        topRight: Radius.circular(20),
      ),
    ),
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildNavItem(Icons.home, 'Accueil', true, () {}),
        _buildNavItem(Icons.category_outlined, 'Catalogue', false,
            () => Get.toNamed('/catalogue')),
        _buildNavItemCart(), // ← remplace l'ancien bouton panier
        _buildNavItem(Icons.favorite_outline, 'Favoris', false, () {}),
        _buildNavItem(Icons.person_outline, 'Profil', false,
            () => Get.toNamed('/profile')),
      ],
    ),
  );
}
  Widget _buildNavItem(
      IconData icon, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: active ? kRed : Colors.white, size: 22),
          const SizedBox(height: 3),
          Text(label,
              style: TextStyle(
                  color: active ? kRed : Colors.white, fontSize: 10)),
        ],
      ),
    );
  }
 Widget _buildNavItemCart() {
  return GestureDetector(
    onTap: () => Get.toNamed('/cart'),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(Icons.shopping_cart_outlined,
                color: Colors.white, size: 22),
            // Badge uniquement si CartController disponible
            if (Get.isRegistered<CartController>())
              Obx(() {
                final count = Get.find<CartController>().itemCount;
                if (count == 0) return const SizedBox();
                return Positioned(
                  right: -8, top: -6,
                  child: Container(
                    width: 16, height: 16,
                    decoration: const BoxDecoration(
                      color: kRed,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      count > 9 ? '9+' : '$count',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                );
              }),
          ],
        ),
        const SizedBox(height: 3),
        const Text('Panier',
            style: TextStyle(color: Colors.white, fontSize: 10)),
      ],
    ),
  );
}
}

// ── BANNER CAROUSEL ──────────────────────────────────────────────────────────

class _BannerCarousel extends StatefulWidget {
  const _BannerCarousel();

  @override
  State<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<_BannerCarousel> {
  final PageController _pageCtrl = PageController();
  int _current = 0;

  final List<_BannerItem> _banners = const [
    _BannerItem(
      icon: Icons.checkroom_outlined,
      badge: 'FFLDA',
      title: 'Nouvelle collection',
      subtitle: 'Tenues officielles France Lutte 2026',
      darkColor: Color(0xFF1A2E6E),
      accentColor: Color(0xFFE8001C),
    ),
    _BannerItem(
      icon: Icons.local_offer_outlined,
      badge: 'PROMO',
      title: 'Offres spéciales',
      subtitle: '-20% sur les équipements',
      darkColor: Color(0xFF0A1628),
      accentColor: Color(0xFF1565C0),
    ),
    _BannerItem(
      icon: Icons.emoji_events_outlined,
      badge: 'LIMITÉ',
      title: 'Édition limitée',
      subtitle: 'Maillots championnats de France',
      darkColor: Color(0xFF0D1242),
      accentColor: Color(0xFFE8001C),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _autoScroll();
  }

  void _autoScroll() {
    Future.delayed(const Duration(seconds: 4), () {
      if (!mounted) return;
      final next = (_current + 1) % _banners.length;
      _pageCtrl.animateToPage(next,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut);
      _autoScroll();
    });
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 160,
            child: PageView.builder(
              controller: _pageCtrl,
              onPageChanged: (i) => setState(() => _current = i),
              itemCount: _banners.length,
              itemBuilder: (_, i) {
                final b = _banners[i];
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(color: b.darkColor),
                    Positioned(
                      left: -30, top: -20,
                      child: Transform.rotate(
                        angle: -0.3,
                        child: Container(
                          width: 160, height: 220,
                          color: b.accentColor.withOpacity(0.55),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 60, top: -20,
                      child: Transform.rotate(
                        angle: -0.3,
                        child: Container(
                          width: 100, height: 220,
                          color: const Color(0xFF4A90D9).withOpacity(0.35),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 10, top: 0, bottom: 0,
                      child: Icon(b.icon, size: 90,
                          color: Colors.white.withOpacity(0.08)),
                    ),
                    Positioned(
                      right: 16, top: 0, bottom: 0,
                      width: MediaQuery.of(context).size.width * 0.58,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: b.accentColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(b.badge,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 2)),
                          ),
                          const SizedBox(height: 8),
                          Text(b.title.toUpperCase(),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1)),
                          const SizedBox(height: 4),
                          Text(b.subtitle,
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.75),
                                  fontSize: 11)),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text('VOIR PLUS →',
                                style: TextStyle(
                                    color: b.darkColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1)),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            _banners.length,
            (i) => GestureDetector(
              onTap: () => _pageCtrl.animateToPage(i,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeInOut),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: _current == i ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _current == i ? kRed : kNavyBorder,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BannerItem {
  final IconData icon;
  final String badge;
  final String title;
  final String subtitle;
  final Color darkColor;
  final Color accentColor;

  const _BannerItem({
    required this.icon,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.darkColor,
    required this.accentColor,
  });
}