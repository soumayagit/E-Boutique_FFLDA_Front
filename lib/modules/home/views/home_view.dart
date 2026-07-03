import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/app_constants.dart';
import '../../users/controllers/user_controller.dart';
import '../../catalog/controllers/catalog_controller.dart';
import '../../catalog/models/product_model.dart';
import '../../cart/controllers/cart_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  static const Color primaryDark = Color(0xFF0D1B3E);
  static const Color primaryRed  = Color(0xFFE30613);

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

  late CartController _cartController;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _cartController = Get.put(CartController(), permanent: true);
  }

  void _logout() {
    Get.back();
    Future.delayed(const Duration(milliseconds: 200), () {
      Get.dialog(AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Déconnexion',
            style: TextStyle(
                color: primaryDark, fontSize: 16, fontWeight: FontWeight.w700)),
        content: const Text('Voulez-vous vraiment vous déconnecter ?',
            style: TextStyle(fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove('access_token');
              if (Get.isRegistered<CartController>()) {
                Get.find<CartController>().cart.value = null;
              }
              Get.offAllNamed('/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryRed,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Se déconnecter',
                style: TextStyle(color: Colors.white, fontSize: 13)),
          ),
        ],
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF0F2F5),
      drawer: _buildDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeroRow(),
                    const SizedBox(height: 20),
                    _buildCategoriesSection(),
                    const SizedBox(height: 20),
                    _buildNouveautesSection(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Drawer ────────────────────────────────────────────────────────────────

  Widget _buildDrawer() {
    final userCtrl = Get.find<UserController>();
    return Drawer(
      width: 280,
      backgroundColor: primaryDark,
      child: SafeArea(
        child: Column(
          children: [
            // Header profil
            Obx(() {
              final user = userCtrl.user.value;
              final initials = user != null
                  ? '${user.firstName.isNotEmpty ? user.firstName[0] : ''}${user.lastName.isNotEmpty ? user.lastName[0] : ''}'
                      .toUpperCase()
                  : '?';
              final role = user?.role ?? '';
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                builder: (_, value, child) =>
                    Opacity(opacity: value, child: child),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    border: Border(
                        bottom:
                            BorderSide(color: Colors.white12, width: 0.5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0.8, end: 1.0),
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.elasticOut,
                            builder: (_, v, child) =>
                                Transform.scale(scale: v, child: child),
                            child: Container(
                              width: 52, height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: primaryRed,
                                border: Border.all(
                                    color: Colors.white24, width: 1.5),
                              ),
                              child: Center(
                                child: Text(initials,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: () => Get.back(),
                            child: Container(
                              width: 32, height: 32,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white10),
                              child: const Icon(Icons.close,
                                  color: Colors.white54, size: 18),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        user != null
                            ? '${user.firstName} ${user.lastName}'
                            : 'Mon compte',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700),
                      ),
                      if (user?.email != null) ...[
                        const SizedBox(height: 2),
                        Text(user!.email,
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 12)),
                      ],
                      if (role.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white12,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(role,
                              style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1)),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),

            // Items navigation avec animation
            Expanded(
              child: SingleChildScrollView(
                child: Obx(() {
                  final role =
                      Get.find<UserController>().user.value?.role ?? '';
                  final isAdmin = role == 'ADMIN' ||
                      role == 'SUPER_ADMIN' ||
                      role == 'MANAGER';

                  final items = <_DrawerItemData>[
                    _DrawerItemData(Icons.home_outlined, 'Accueil',
                        isActive: true, onTap: () => Get.back()),
                    _DrawerItemData(Icons.category_outlined, 'Catalogue',
                        onTap: () {
                          Get.back();
                          Get.toNamed('/catalogue');
                        }),
                    _DrawerItemData(Icons.shopping_cart_outlined, 'Mon panier',
                        isCart: true, onTap: () {
                          Get.back();
                          Get.toNamed('/cart');
                        }),
                    _DrawerItemData(
                        Icons.receipt_long_outlined, 'Mes commandes',
                        onTap: () {
                          Get.back();
                          Get.toNamed('/orders');
                        }),
                    _DrawerItemData(Icons.favorite_outline, 'Favoris',
                        onTap: () => Get.back()),
                    _DrawerItemData(Icons.person_outline, 'Mon profil',
                        onTap: () {
                          Get.back();
                          Get.toNamed('/profile');
                        }),
                  ];

                  if (isAdmin) {
                    items.addAll([
                      _DrawerItemData(null, 'SECTION_ADMIN'),
                      _DrawerItemData(
                          Icons.add_circle_outline, 'Ajouter produit',
                          onTap: () {
                            Get.back();
                            Get.toNamed('/admin/products/add');
                          }),
                      _DrawerItemData(
                          Icons.shopping_bag_outlined, 'Gérer produits',
                          onTap: () {
                            Get.back();
                            Get.toNamed('/admin/products');
                          }),
                      _DrawerItemData(
                          Icons.list_alt_outlined, 'Toutes commandes',
                          onTap: () {
                            Get.back();
                            Get.toNamed('/orders',
                                arguments: {'isAdmin': true});
                          }),
                    ]);
                  }

                  return _AnimatedDrawerList(
                    items:           items,
                    cartController:  _cartController,
                  );
                }),
              ),
            ),

            // Déconnexion
            Container(
              decoration: const BoxDecoration(
                border: Border(
                    top: BorderSide(color: Colors.white12, width: 0.5)),
              ),
              child: _DrawerTile(
                icon:  Icons.logout,
                label: 'Déconnexion',
                color: Colors.white38,
                onTap: _logout,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    final userCtrl = Get.find<UserController>();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: primaryDark,
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _scaffoldKey.currentState?.openDrawer(),
            child: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: Colors.white12,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _bar(16),
                  const SizedBox(height: 4),
                  _bar(16),
                  const SizedBox(height: 4),
                  _bar(10),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          FranceLutteLogo(size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Obx(() {
              final u    = userCtrl.user.value;
              final name = u != null
                  ? '${u.firstName} ${u.lastName}'.trim()
                  : '';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('E-Boutique FFLDA',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  if (name.isNotEmpty)
                    Text('Bonjour, $name 👋',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 11)),
                ],
              );
            }),
          ),
          GestureDetector(
            onTap: () => Get.toNamed('/cart'),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.shopping_cart_outlined,
                    color: Colors.white, size: 24),
                Obx(() {
                  final count = _cartController.itemCount;
                  if (count == 0) return const SizedBox();
                  return Positioned(
                    right: -6, top: -6,
                    child: Container(
                      width: 16, height: 16,
                      decoration: const BoxDecoration(
                          color: primaryRed, shape: BoxShape.circle),
                      child: Center(
                        child: Text('$count',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar(double width) => Container(
      width: width, height: 2,
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(1)));

  // ── Hero ──────────────────────────────────────────────────────────────────

  Widget _buildHeroRow() {
    final userCtrl = Get.find<UserController>();
    final w        = MediaQuery.of(context).size.width;
    if (w < 600) {
      return Column(children: [
        _buildHeroCard(userCtrl),
        const SizedBox(height: 14),
        const _BannerCarousel(),
      ]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 240, child: _buildHeroCard(userCtrl)),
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
        border: Border.all(color: const Color(0xFFE0E4F0), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Obx(() {
            final name = userCtrl.user.value?.firstName ?? '';
            return Text(
              name.isNotEmpty ? 'Bonjour $name 👋' : 'Bienvenue sur',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            );
          }),
          const SizedBox(height: 6),
          const Text('E-Boutique FFLDA',
              style: TextStyle(
                  color: primaryDark, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity, height: 42,
            child: ElevatedButton(
              onPressed: () => Get.toNamed('/catalogue'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryRed,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Découvrir →',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  // ── Catégories ────────────────────────────────────────────────────────────

  Widget _buildCategoriesSection() {
    return LayoutBuilder(builder: (context, constraints) {
      final w         = constraints.maxWidth;
      final crossAxis = w < 600 ? 2 : w < 900 ? 3 : 4;
      final itemWidth =
          (constraints.maxWidth - (crossAxis - 1) * 10) / crossAxis;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Catégories', () => Get.toNamed('/catalogue')),
          const SizedBox(height: 12),
          Builder(builder: (context) {
            final catalogCtrl = Get.find<CatalogController>();
            return Obx(() {
              if (catalogCtrl.isLoading.value) {
                return const SizedBox(
                    height: 100,
                    child: Center(
                        child: CircularProgressIndicator(color: primaryRed)));
              }
              final cats = catalogCtrl.categories;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: List.generate(
                  cats.length > 4 ? 4 : cats.length,
                  (i) {
                    final cat = cats[i];
                    return SizedBox(
                      width: itemWidth,
                      height: itemWidth * 1.1,
                      child: GestureDetector(
                        onTap: () =>
                            Get.toNamed('/products', arguments: cat),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: const Color(0xFFE0E4F0), width: 0.8),
                          ),
                          child: Column(
                            children: [
                              Expanded(
                                flex: 6,
                                child: ClipRRect(
                                  borderRadius: const BorderRadius.only(
                                    topLeft:  Radius.circular(12),
                                    topRight: Radius.circular(12),
                                  ),
                                  child: Container(
                                    width: double.infinity,
                                    color: _cardColors[i % _cardColors.length],
                                    child: cat.imageUrl != null
                                        ? Image.network(cat.imageUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                Center(
                                                    child: Icon(
                                                        _catIcons[i % _catIcons.length],
                                                        color: _iconColors[i % _iconColors.length],
                                                        size: 36)))
                                        : Center(
                                            child: Icon(
                                                _catIcons[i % _catIcons.length],
                                                color: _iconColors[i % _iconColors.length],
                                                size: 36)),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 4,
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Center(
                                    child: Text(cat.name,
                                        style: const TextStyle(
                                            color: primaryDark,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis),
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
    });
  }

  // ── Nouveautés ────────────────────────────────────────────────────────────

  Widget _buildNouveautesSection() {
    return LayoutBuilder(builder: (context, constraints) {
      final w         = constraints.maxWidth;
      final crossAxis = w < 600 ? 1 : w < 900 ? 2 : 4;
      final aspect    = w < 600 ? 1.2 : w < 900 ? 1.0 : 0.95;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Nouveautés', () => Get.toNamed('/catalogue')),
          const SizedBox(height: 12),
          FutureBuilder(
            future: _fetchLatestProducts(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                    height: 100,
                    child: Center(
                        child: CircularProgressIndicator(color: primaryRed)));
              }
              if (!snapshot.hasData || (snapshot.data as List).isEmpty) {
                return const SizedBox.shrink();
              }
              final products = snapshot.data as List<ProductModel>;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount:   crossAxis,
                  crossAxisSpacing: 12,
                  mainAxisSpacing:  12,
                  childAspectRatio: aspect,
                ),
                itemCount:   products.length,
                itemBuilder: (_, i) => _buildProductCard(products[i], i),
              );
            },
          ),
        ],
      );
    });
  }

  Widget _sectionHeader(String title, VoidCallback onTap) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: const TextStyle(
                color: primaryDark, fontSize: 15, fontWeight: FontWeight.w700)),
        GestureDetector(
          onTap: onTap,
          child: const Text('Tout voir →',
              style: TextStyle(
                  color: primaryRed, fontSize: 12, fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }

  Future<List<ProductModel>> _fetchLatestProducts() async {
    try {
      final response = await http.get(Uri.parse(
          'http://localhost:3000/api/v1/products/latest?limit=4'));
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((j) => ProductModel.fromJson(j)).toList();
      }
    } catch (_) {}
    return [];
  }

  Widget _buildProductCard(ProductModel product, int index) {
    return GestureDetector(
      onTap: () => Get.toNamed('/products', arguments: {
      'categoryId': product.categoryId,
      'categoryName': product.categoryName,
    }),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF0F0F0)),
        ),
        child: Column(
          children: [
            Expanded(
              flex: 5,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft:  Radius.circular(14),
                      topRight: Radius.circular(14),
                    ),
                    child: Container(
                      width: double.infinity,
                      color: _cardColors[index % _cardColors.length],
                      child: product.imageUrl != null
                          ? Image.network(product.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Center(
                                  child: Icon(Icons.inventory_2_outlined,
                                      color: _iconColors[
                                          index % _iconColors.length],
                                      size: 36)))
                          : Center(
                              child: Icon(Icons.inventory_2_outlined,
                                  color: _iconColors[
                                      index % _iconColors.length],
                                  size: 36)),
                    ),
                  ),
                  Positioned(
                    top: 8, right: 8,
                    child: Container(
                      width: 28, height: 28,
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(50)),
                      child: const Icon(Icons.favorite_outline,
                          color: primaryRed, size: 16),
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
                              borderRadius: BorderRadius.circular(8)),
                          child: const Row(
                            children: [
                              Icon(Icons.add, color: Colors.white, size: 11),
                              SizedBox(width: 3),
                              Text('Voir',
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
}

// ── Data class ────────────────────────────────────────────────────────────────

class _DrawerItemData {
  final IconData? icon;
  final String    label;
  final bool      isActive;
  final bool      isCart;
  final VoidCallback? onTap;

  const _DrawerItemData(this.icon, this.label,
      {this.isActive = false, this.isCart = false, this.onTap});
}

// ── Liste animée ──────────────────────────────────────────────────────────────

class _AnimatedDrawerList extends StatefulWidget {
  final List<_DrawerItemData> items;
  final CartController        cartController;

  const _AnimatedDrawerList({
    required this.items,
    required this.cartController,
  });

  @override
  State<_AnimatedDrawerList> createState() => _AnimatedDrawerListState();
}

class _AnimatedDrawerListState extends State<_AnimatedDrawerList> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 80), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    int animIndex = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        ...widget.items.map((item) {
          if (item.label == 'SECTION_ADMIN') {
            return const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Text('ADMINISTRATION',
                  style: TextStyle(
                      color: Colors.white30,
                      fontSize: 10,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w600)),
            );
          }
          final i = animIndex++;
          return AnimatedSlide(
            offset:   _visible ? Offset.zero : const Offset(-0.25, 0),
            duration: Duration(milliseconds: 200 + i * 45),
            curve:    Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity:  _visible ? 1.0 : 0.0,
              duration: Duration(milliseconds: 180 + i * 45),
              curve:    Curves.easeOut,
              child: item.isCart
                  ? _CartDrawerTile(
                      cartController: widget.cartController,
                      onTap:          item.onTap)
                  : _DrawerTile(
                      icon:     item.icon!,
                      label:    item.label,
                      isActive: item.isActive,
                      color:    item.isActive ? Colors.white : Colors.white60,
                      onTap:    item.onTap),
            ),
          );
        }),
        const SizedBox(height: 16),
      ],
    );
  }
}

// ── Drawer tile avec effet press ──────────────────────────────────────────────

class _DrawerTile extends StatefulWidget {
  final IconData icon;
  final String   label;
  final bool     isActive;
  final Color    color;
  final VoidCallback? onTap;

  const _DrawerTile({
    required this.icon,
    required this.label,
    this.isActive = false,
    this.color    = Colors.white60,
    this.onTap,
  });

  @override
  State<_DrawerTile> createState() => _DrawerTileState();
}

class _DrawerTileState extends State<_DrawerTile> {
  bool _pressed = false;
  bool _hovered = false; // ← ajouter

  @override
  Widget build(BuildContext context) {
    return MouseRegion( // ← wrapper MouseRegion
      onEnter:  (_) => setState(() => _hovered = true),
      onExit:   (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTapDown:   (_) => setState(() => _pressed = true),
        onTapUp:     (_) => setState(() => _pressed = false),
        onTapCancel: ()  => setState(() => _pressed = false),
        onTap:       widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: _pressed
                ? Colors.white.withOpacity(0.15)
                : _hovered  // ← effet hover
                    ? Colors.white10
                    : widget.isActive
                        ? const Color(0xFFE30613).withOpacity(0.15)
                        : Colors.transparent,
            border: widget.isActive
                ? const Border(
                    left: BorderSide(color: Color(0xFFE30613), width: 3))
                : _hovered  // ← bordure au hover
                    ? const Border(
                        left: BorderSide(color: Colors.white24, width: 3))
                    : null,
          ),
          child: Row(
            children: [
              AnimatedScale(
                scale:    _pressed ? 0.85 : _hovered ? 1.1 : 1.0, // ← scale hover
                duration: const Duration(milliseconds: 150),
                child: Icon(widget.icon,
                    color: _hovered
                        ? Colors.white  // ← icône blanche au hover
                        : widget.color,
                    size: 20),
              ),
              const SizedBox(width: 14),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 150),
                style: TextStyle(
                  color: _hovered
                      ? Colors.white  // ← texte blanc au hover
                      : widget.color,
                  fontSize: 14,
                  fontWeight: widget.isActive || _hovered
                      ? FontWeight.w600
                      : FontWeight.normal,
                ),
                child: Text(widget.label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Cart tile avec badge ──────────────────────────────────────────────────────

class _CartDrawerTile extends StatefulWidget {
  final CartController cartController;
  final VoidCallback?  onTap;

  const _CartDrawerTile({
    required this.cartController,
    this.onTap,
  });

  @override
  State<_CartDrawerTile> createState() => _CartDrawerTileState();
}

class _CartDrawerTileState extends State<_CartDrawerTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown:   (_) => setState(() => _pressed = true),
      onTapUp:     (_) => setState(() => _pressed = false),
      onTapCancel: ()  => setState(() => _pressed = false),
      onTap:       widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        color: _pressed ? Colors.white10 : Colors.transparent,
        child: Row(
          children: [
            AnimatedScale(
              scale:    _pressed ? 0.85 : 1.0,
              duration: const Duration(milliseconds: 120),
              child: const Icon(Icons.shopping_cart_outlined,
                  color: Colors.white60, size: 20),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Text('Mon panier',
                  style: TextStyle(color: Colors.white60, fontSize: 14)),
            ),
            Obx(() {
              final count = widget.cartController.itemCount;
              if (count == 0) return const SizedBox();
              return AnimatedScale(
                scale:    1.0,
                duration: const Duration(milliseconds: 300),
                curve:    Curves.elasticOut,
                child: Container(
                  width: 20, height: 20,
                  decoration: const BoxDecoration(
                      color: Color(0xFFE30613), shape: BoxShape.circle),
                  child: Center(
                    child: Text('$count',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ── Banner Carousel ───────────────────────────────────────────────────────────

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
      icon: Icons.checkroom_outlined, badge: 'FFLDA',
      title: 'Nouvelle collection',
      subtitle: 'Tenues officielles France Lutte 2026',
      darkColor: Color(0xFF1A2E6E), accentColor: Color(0xFFE8001C),
    ),
    _BannerItem(
      icon: Icons.local_offer_outlined, badge: 'PROMO',
      title: 'Offres spéciales', subtitle: '-20% sur les équipements',
      darkColor: Color(0xFF0A1628), accentColor: Color(0xFF1565C0),
    ),
    _BannerItem(
      icon: Icons.emoji_events_outlined, badge: 'LIMITÉ',
      title: 'Édition limitée',
      subtitle: 'Maillots championnats de France',
      darkColor: Color(0xFF0D1242), accentColor: Color(0xFFE8001C),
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
              controller:    _pageCtrl,
              onPageChanged: (i) => setState(() => _current = i),
              itemCount:     _banners.length,
              itemBuilder:   (_, i) {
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
                                borderRadius: BorderRadius.circular(4)),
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
                                borderRadius: BorderRadius.circular(4)),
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
          children: List.generate(_banners.length, (i) => GestureDetector(
            onTap: () => _pageCtrl.animateToPage(i,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeInOut),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width:  _current == i ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: _current == i
                    ? const Color(0xFFE30613)
                    : const Color(0xFFD0D4E0),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          )),
        ),
      ],
    );
  }
}

class _BannerItem {
  final IconData icon;
  final String   badge, title, subtitle;
  final Color    darkColor, accentColor;
  const _BannerItem({
    required this.icon, required this.badge, required this.title,
    required this.subtitle, required this.darkColor, required this.accentColor,
  });
}

// ── Logo ──────────────────────────────────────────────────────────────────────

class FranceLutteLogo extends StatelessWidget {
  final double size;
  const FranceLutteLogo({super.key, this.size = 46});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE30613), width: 1.5),
      ),
      child: Center(
        child: Text('FL',
            style: TextStyle(
                color: const Color(0xFF0D1B3E),
                fontSize: size * 0.3,
                fontWeight: FontWeight.w900)),
      ),
    );
  }
}