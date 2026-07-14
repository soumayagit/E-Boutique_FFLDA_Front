import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/app_constants.dart';
import '../../users/controllers/user_controller.dart';
import '../../catalog/controllers/catalog_controller.dart';
import '../../catalog/models/category_model.dart';
import '../../catalog/models/product_model.dart';
import '../../cart/controllers/cart_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../catalog/views/product_detail_page.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  static const Color primaryDark = Color(0xFF0D1B3E);
  static const Color primaryRed  = Color(0xFFE30613);
  static const Color primaryBlue = Color(0xFF185FA5);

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

  CartController? _cartController;
  bool _isGuest = true;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _checkAuthState();
  }

  Future<void> _checkAuthState() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    setState(() => _isGuest = token == null);

    if (!_isGuest) {
      _cartController = Get.put(CartController(), permanent: true);
    }

    // ── Ouvre automatiquement le drawer si demandé (ex: après paiement) ──
    final args = Get.arguments;
    if (!_isGuest && args is Map && args['openDrawer'] == true) {
      await Future.delayed(const Duration(milliseconds: 1500));
      if (mounted) {
        _scaffoldKey.currentState?.openDrawer();
      }
    }
  }

  Future<void> _requireAuth(VoidCallback onAuthenticated) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    if (token == null) {
      Get.toNamed('/login');
      return;
    }
    onAuthenticated();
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
              if (Get.isRegistered<UserController>()) {
                Get.find<UserController>().user.value = null;
              }
              setState(() => _isGuest = true);
              Get.offAllNamed('/home');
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
      drawer: _isGuest ? null : _buildDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            _buildPromoBanner(),
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const HeroSection(),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_isGuest) _buildGuestBanner(),
                          if (_isGuest) const SizedBox(height: 16),
                          _buildCategoriesSection(),
                          const SizedBox(height: 20),
                          _buildNouveautesSection(),
                        ],
                      ),
                    ),
                    _buildFooter(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Bandeau promo ─────────────────────────────────────────────────────────

  Widget _buildPromoBanner() {
    return Container(
      width: double.infinity,
      color: primaryDark,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Text(
        'LIVRAISON OFFERTE DÈS 80€ · BOUTIQUE OFFICIELLE DE LA LUTTE FRANÇAISE',
        textAlign: TextAlign.center,
        maxLines: 2,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          height: 1.3,
        ),
      ),
    );
  }

  // ── Bandeau visiteur ─────────────────────────────────────────────────────

  Widget _buildGuestBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F1FB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: primaryBlue, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Vous naviguez en tant que visiteur — connectez-vous pour voir le détail et commander.',
              style: TextStyle(fontSize: 12.5, color: primaryBlue.withOpacity(0.9)),
            ),
          ),
        ],
      ),
    );
  }

  // ── Footer (4 colonnes) ──────────────────────────────────────────────────

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      color: primaryDark,
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 0),
      child: Column(
        children: [
          LayoutBuilder(builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 700;

            final logoColumn = Expanded(
              flex: isWide ? 2 : 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FranceLutteLogo(size: 32),
                      const SizedBox(width: 8),
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            height: 1.15,
                          ),
                          children: [
                            TextSpan(
                                text: 'FRANCE\n',
                                style: TextStyle(color: Colors.white)),
                            TextSpan(
                                text: 'LUTTE',
                                style: TextStyle(color: primaryRed)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: isWide ? 260 : double.infinity,
                    child: Text(
                      'La boutique officielle de la Fédération Française de Lutte. Équipements, textile et accessoires pour tous les lutteurs.',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 12.5,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            );

            final linkColumns = Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _footerColumn('BOUTIQUE',
                      ['Maillots', 'Chaussures', 'Textile', 'Accessoires']),
                ),
                Expanded(
                  child: _footerColumn('AIDE', [
                    'Livraison',
                    'Retours',
                    'Guide des tailles',
                    'Contact'
                  ]),
                ),
                Expanded(
                  child: _footerColumn('FÉDÉRATION', [
                    'À propos',
                    'Clubs',
                    'Compétitions',
                    'Actualités'
                  ]),
                ),
              ],
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  logoColumn,
                  Expanded(flex: 3, child: linkColumns),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                logoColumn,
                const SizedBox(height: 32),
                linkColumns,
              ],
            );
          }),
          const SizedBox(height: 32),
          Container(
            decoration: const BoxDecoration(
              border: Border(
                  top: BorderSide(color: Colors.white12, width: 0.5)),
            ),
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Text(
              '© 2026 FFLUTTE — Tous droits réservés',
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _footerColumn(String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title,
            style: const TextStyle(
                color: primaryRed,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8)),
        const SizedBox(height: 16),
        ...items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                item,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.65),
                  fontSize: 13,
                ),
              ),
            )),
      ],
    );
  }

  // ── Drawer (uniquement si connecté) ─────────────────────────────────────

  Widget _buildDrawer() {
    final userCtrl = Get.find<UserController>();
    return Drawer(
      width: 280,
      backgroundColor: primaryDark,
      child: SafeArea(
        child: Column(
          children: [
            Obx(() {
              final user = userCtrl.user.value;
              final initials = user != null
                  ? '${user.firstName.isNotEmpty ? user.firstName[0] : ''}${user.lastName.isNotEmpty ? user.lastName[0] : ''}'
                      .toUpperCase()
                  : '?';
              final role = user?.role ?? '';
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  border: Border(
                      bottom: BorderSide(color: Colors.white12, width: 0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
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
                        const Spacer(),
                        GestureDetector(
                          onTap: () => Get.back(),
                          child: Container(
                            width: 32, height: 32,
                            decoration: const BoxDecoration(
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
              );
            }),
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
                        },
                        trailing: const _PendingOrdersBadge()),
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
        Icons.category_outlined, 'Ajouter catégorie',
        onTap: () {
          Get.back();
          Get.toNamed('/admin/categories/add');
        }),
    _DrawerItemData(
        Icons.local_offer_outlined, 'Codes promo',
        onTap: () {
          Get.back();
          Get.toNamed('/admin/promo');
        }),
  ]);
}

                  return _AnimatedDrawerList(
                    items: items,
                    cartController: _cartController,
                  );
                }),
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                border: Border(
                    top: BorderSide(color: Colors.white12, width: 0.5)),
              ),
              child: _DrawerTile(
                icon: Icons.logout,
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
    return LayoutBuilder(builder: (context, constraints) {
      final isWide = constraints.maxWidth >= 900;

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            bottom: BorderSide(color: Color(0xFFE8E8E8), width: 1),
          ),
        ),
        child: Row(
          children: [
            if (!_isGuest)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: GestureDetector(
                  onTap: () => _scaffoldKey.currentState?.openDrawer(),
                  child: const Icon(Icons.menu, color: primaryDark, size: 24),
                ),
              ),
            FranceLutteLogo(size: 36),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text('FÉDÉRATION FRANÇAISE',
                    style: TextStyle(
                        color: primaryDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                        height: 1.1)),
                Text('LUTTE',
                    style: TextStyle(
                        color: primaryRed,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        height: 1.15)),
              ],
            ),
            const SizedBox(width: 32),
            if (isWide)
              Expanded(
                child: Builder(builder: (context) {
                  if (!Get.isRegistered<CatalogController>()) {
                    return const SizedBox();
                  }
                  final catalogCtrl = Get.find<CatalogController>();
                  return Obx(() {
                    final cats = catalogCtrl.categories;
                    return Row(
                      children: [
                        _navLink('TOUT', () => Get.toNamed('/catalogue')),
                        ...cats.take(5).map((cat) => _navLink(
                              cat.name.toUpperCase(),
                              () => Get.toNamed('/products', arguments: cat),
                            )),
                      ],
                    );
                  });
                }),
              )
            else
              const Spacer(),
            if (_isGuest)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ElevatedButton(
                  onPressed: () => Get.toNamed('/login'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryRed,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                  ),
                  child: const Text('Se connecter',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            GestureDetector(
              onTap: () {
                if (_isGuest) {
                  Get.toNamed('/login');
                } else {
                  Get.toNamed('/cart');
                }
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.shopping_cart_outlined,
                      color: primaryDark, size: 22),
                  if (_cartController != null)
                    Obx(() {
                      final count = _cartController!.itemCount;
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
            const _SearchIconButton(),
          ],
        ),
      );
    });
  }

  Widget _navLink(String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 28),
      child: GestureDetector(
        onTap: onTap,
        child: Text(label,
            style: const TextStyle(
                color: primaryDark,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5)),
      ),
    );
  }

  // ── Catégories ────────────────────────────────────────────────────────────

  Widget _buildCategoriesSection() {
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final crossAxis = w < 600 ? 2 : w < 900 ? 3 : 4;
      final itemWidth =
          (constraints.maxWidth - (crossAxis - 1) * 10) / crossAxis;

      final catalogCtrl = Get.find<CatalogController>();

      return Obx(() {
        final isLoading = catalogCtrl.isLoading.value;
        final cats = catalogCtrl.categories;
        final hasData = !isLoading && cats.isNotEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'Catégories',
              () => Get.toNamed('/catalogue'),
              showLink: hasData,
            ),
            const SizedBox(height: 12),
            if (isLoading)
              const SizedBox(
                  height: 100,
                  child: Center(
                      child: CircularProgressIndicator(color: primaryRed)))
            else if (cats.isEmpty)
              _buildEmptyState(
                icon: Icons.category_outlined,
                message: 'Aucune catégorie disponible pour le moment',
              )
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: List.generate(
                  cats.length > 4 ? 4 : cats.length,
                  (i) {
                    final cat = cats[i];
                    return SizedBox(
                      width: itemWidth,
                      height: itemWidth * 0.95,
                      child: GestureDetector(
                        onTap: () => Get.toNamed('/products', arguments: cat),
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
                                flex: 4,
                                child: ClipRRect(
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(12),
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
                                flex: 3,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 6),
                                  child: Center(
                                    child: Text(cat.name,
                                        style: const TextStyle(
                                            color: primaryDark,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700),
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
              ),
          ],
        );
      });
    });
  }

  // ── Nouveautés ────────────────────────────────────────────────────────────

  Widget _buildNouveautesSection() {
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final crossAxis = w < 600 ? 1 : w < 900 ? 2 : 4;
      final aspect = w < 600 ? 1.2 : w < 900 ? 1.0 : 0.95;

      return FutureBuilder(
        future: _fetchLatestProducts(),
        builder: (context, snapshot) {
          final isLoading =
              snapshot.connectionState == ConnectionState.waiting;
          final products = (snapshot.data as List<ProductModel>?) ?? [];
          final hasData = !isLoading && products.isNotEmpty;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeader(
                'Nouveautés',
                () => Get.toNamed('/catalogue'),
                showLink: hasData,
              ),
              const SizedBox(height: 12),
              if (isLoading)
                const SizedBox(
                    height: 100,
                    child: Center(
                        child: CircularProgressIndicator(color: primaryRed)))
              else if (products.isEmpty)
                _buildEmptyState(
                  icon: Icons.new_releases_outlined,
                  message: 'Aucune nouveauté pour le moment',
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxis,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: aspect,
                  ),
                  itemCount: products.length,
                  itemBuilder: (_, i) => _buildProductCard(products[i], i),
                ),
            ],
          );
        },
      );
    });
  }

  Widget _sectionHeader(String title, VoidCallback onTap, {bool showLink = true}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: const TextStyle(
                color: primaryDark, fontSize: 15, fontWeight: FontWeight.w700)),
        if (showLink)
          GestureDetector(
            onTap: onTap,
            child: const Text('Tout voir →',
                style: TextStyle(
                    color: primaryRed, fontSize: 12, fontWeight: FontWeight.w500)),
          ),
      ],
    );
  }

  Widget _buildEmptyState({required IconData icon, required String message}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E4F0), width: 0.8),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: Colors.grey.shade400),
          const SizedBox(height: 10),
          Text(
            message,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<List<ProductModel>> _fetchLatestProducts() async {
    try {
      final response = await http.get(Uri.parse(
          'https://boutique-fflda.fr/api/v1/products/latest?limit=4'));
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((j) => ProductModel.fromJson(j)).toList();
      }
    } catch (_) {}
    return [];
  }

  Widget _buildProductCard(ProductModel product, int index) {
    return GestureDetector(
      onTap: () => Get.to(() => ProductDetailPage(product: product)),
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
                      topLeft: Radius.circular(14),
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
                  if (!_isGuest)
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

// ── Badge : nombre de commandes en attente ────────────────────────────────

class _PendingOrdersBadge extends StatefulWidget {
  const _PendingOrdersBadge();

  @override
  State<_PendingOrdersBadge> createState() => _PendingOrdersBadgeState();
}

class _PendingOrdersBadgeState extends State<_PendingOrdersBadge> {
  int _pendingCount = 0;

  @override
  void initState() {
    super.initState();
    _fetchPendingCount();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) _fetchPendingCount();
    });
  }

  Future<void> _fetchPendingCount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      if (token == null) return;

      final response = await http.get(
        Uri.parse('https://boutique-fflda.fr/api/v1/orders'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> orders = jsonDecode(response.body);
        final count = orders
            .where((o) =>
                o['status'] == 'PENDING' ||
                o['status'] == 'CONFIRMED' ||
                o['status'] == 'AWAITING_ADMIN_REVIEW')
            .length;
        if (mounted) setState(() => _pendingCount = count);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_pendingCount == 0) return const SizedBox();
    return Container(
      width: 18, height: 18,
      decoration: const BoxDecoration(
          color: Color(0xFFE30613), shape: BoxShape.circle),
      child: Center(
        child: Text('$_pendingCount',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w700)),
      ),
    );
  }
}

// ── Hero section ────────────────────────────────────────────────────

class HeroSection extends StatelessWidget {
  const HeroSection({super.key});

  static const Color primaryDark = Color(0xFF0D1B3E);
  static const Color primaryRed = Color(0xFFE30613);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final isWide = constraints.maxWidth >= 900;
      final heroHeight = isWide ? 350.0 : 420.0;
      final titleSize = isWide ? 56.0 : 30.0;

      return ClipRRect(
        borderRadius: BorderRadius.circular(isWide ? 0 : 20),
        child: Container(
          height: heroHeight,
          width: double.infinity,
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/images/carousel/wrestling-2.jpg'),
              fit: BoxFit.cover,
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  primaryDark.withOpacity(0.55),
                  primaryDark.withOpacity(0.75),
                  primaryDark.withOpacity(0.95),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  isWide ? 80 : 24, 32, isWide ? 80 : 24, 32),
              child: ConstrainedBox(
                constraints:
                    BoxConstraints(maxWidth: isWide ? 700 : double.infinity),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Text(
                      'COLLECTION OFFICIELLE 2026',
                      style: TextStyle(
                        color: primaryRed,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontSize: titleSize,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                        ),
                        children: const [
                          TextSpan(
                            text: "L'ÉQUIPEMENT DES\n",
                            style: TextStyle(color: Colors.white),
                          ),
                          TextSpan(
                            text: 'CHAMPIONS',
                            style: TextStyle(color: primaryRed),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Maillots, chaussures et textile portés par l'Équipe de France. La performance au service de tous les lutteurs.",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: isWide ? 16 : 13,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 28),
                    ElevatedButton(
                      onPressed: () => Get.toNamed('/catalogue'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryRed,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('DÉCOUVRIR LA BOUTIQUE',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5)),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward,
                              color: Colors.white, size: 16),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

// ── Icône de recherche extensible ──────────────────────────────────────────

class _SearchIconButton extends StatefulWidget {
  const _SearchIconButton();

  @override
  State<_SearchIconButton> createState() => _SearchIconButtonState();
}

class _SearchIconButtonState extends State<_SearchIconButton> {
  static const Color primaryDark = Color(0xFF0D1B3E);
  bool _expanded = false;
  final TextEditingController _ctrl = TextEditingController();

  void _submit() {
    final query = _ctrl.text.trim();
    if (query.isEmpty) return;
    Get.toNamed('/catalogue', arguments: {'search': query});
    setState(() => _expanded = false);
    _ctrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    if (!_expanded) {
      return IconButton(
        onPressed: () => setState(() => _expanded = true),
        icon: const Icon(Icons.search, color: primaryDark, size: 22),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SizedBox(
        width: 220,
        height: 38,
        child: TextField(
          controller: _ctrl,
          autofocus: true,
          onSubmitted: (_) => _submit(),
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Rechercher...',
            hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            filled: true,
            fillColor: const Color(0xFFF0F2F5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide.none,
            ),
            prefixIcon: const Icon(Icons.search, size: 18),
            suffixIcon: IconButton(
              icon: const Icon(Icons.close, size: 16),
              onPressed: () {
                setState(() => _expanded = false);
                _ctrl.clear();
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ── Data class ────────────────────────────────────────────────────────────────

class _DrawerItemData {
  final IconData? icon;
  final String label;
  final bool isActive;
  final bool isCart;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _DrawerItemData(this.icon, this.label,
      {this.isActive = false,
      this.isCart = false,
      this.trailing,
      this.onTap});
}

// ── Liste animée ──────────────────────────────────────────────────────────────

class _AnimatedDrawerList extends StatefulWidget {
  final List<_DrawerItemData> items;
  final CartController? cartController;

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
            offset: _visible ? Offset.zero : const Offset(-0.25, 0),
            duration: Duration(milliseconds: 200 + i * 45),
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: _visible ? 1.0 : 0.0,
              duration: Duration(milliseconds: 180 + i * 45),
              curve: Curves.easeOut,
              child: item.isCart && widget.cartController != null
                  ? _CartDrawerTile(
                      cartController: widget.cartController!,
                      onTap: item.onTap)
                  : _DrawerTile(
                      icon: item.icon!,
                      label: item.label,
                      isActive: item.isActive,
                      color: item.isActive ? Colors.white : Colors.white60,
                      trailing: item.trailing,
                      onTap: item.onTap),
            ),
          );
        }),
        const SizedBox(height: 16),
      ],
    );
  }
}

// ── Drawer tile avec effet hover/press ────────────────────────────────────────

class _DrawerTile extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final Color color;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _DrawerTile({
    required this.icon,
    required this.label,
    this.isActive = false,
    this.color = Colors.white60,
    this.trailing,
    this.onTap,
  });

  @override
  State<_DrawerTile> createState() => _DrawerTileState();
}

class _DrawerTileState extends State<_DrawerTile> {
  bool _pressed = false;
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: _pressed
                ? Colors.white.withOpacity(0.15)
                : _hovering
                    ? Colors.white.withOpacity(0.08)
                    : widget.isActive
                        ? const Color(0xFFE30613).withOpacity(0.15)
                        : Colors.transparent,
            border: widget.isActive
                ? const Border(
                    left: BorderSide(color: Color(0xFFE30613), width: 3))
                : _hovering
                    ? const Border(
                        left: BorderSide(color: Colors.white24, width: 3))
                    : null,
          ),
          child: Row(
            children: [
              AnimatedScale(
                scale: _pressed ? 0.85 : (_hovering ? 1.05 : 1.0),
                duration: const Duration(milliseconds: 150),
                child: Icon(widget.icon, color: widget.color, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 150),
                  style: TextStyle(
                    color: widget.color,
                    fontSize: 14,
                    fontWeight: widget.isActive
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                  child: Text(widget.label),
                ),
              ),
              if (widget.trailing != null) widget.trailing!,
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
  final VoidCallback? onTap;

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
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        color: _pressed ? Colors.white10 : Colors.transparent,
        child: Row(
          children: [
            AnimatedScale(
              scale: _pressed ? 0.85 : 1.0,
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
                scale: 1.0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.elasticOut,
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