import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../modules/cart/controllers/cart_controller.dart';
import '../../modules/users/controllers/user_controller.dart';

class MainLayout extends StatefulWidget {
  final Widget child;
  final String title;

  const MainLayout({
    super.key,
    required this.child,
    required this.title,
  });

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  static const Color primaryDark = Color(0xFF0D1B3E);
  static const Color primaryRed  = Color(0xFFE30613);

  bool _sidebarOpen = true;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w < 768) _sidebarOpen = false;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      body: SafeArea(
        child: Obx(() {
          // ── Réévalué automatiquement à chaque changement de session ──
          final isGuest = Get.isRegistered<UserController>()
              ? Get.find<UserController>().user.value == null
              : true;

          return Row(
            children: [
              if (!isGuest)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: _sidebarOpen ? 260 : 0,
                  child: _sidebarOpen ? _buildSidebar() : const SizedBox(),
                ),
              Expanded(
                child: Column(
                  children: [
                    isGuest ? _buildGuestTopBar() : _buildTopBar(),
                    Expanded(child: widget.child),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  // ── Top bar ───────────────────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Container(
      color: primaryDark,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => setState(() => _sidebarOpen = !_sidebarOpen),
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.menu, color: Colors.white, size: 20),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(widget.title,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ),
          GestureDetector(
            onTap: () => Get.toNamed('/cart'),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.shopping_cart_outlined,
                    color: Colors.white, size: 24),
                if (Get.isRegistered<CartController>())
                  Obx(() {
                    final count = Get.find<CartController>().itemCount;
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

  // ── Top bar visiteur : juste retour + connexion ──────────────────
  Widget _buildGuestTopBar() {
    return Container(
      color: primaryDark,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(widget.title,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ),
          // ── Panier visible, mais invite à se connecter au clic ──────
          GestureDetector(
            onTap: () {
              Get.snackbar(
                'Connexion requise',
                'Connectez-vous pour accéder à votre panier',
                backgroundColor: primaryRed,
                colorText: Colors.white,
                snackPosition: SnackPosition.TOP,
                margin: const EdgeInsets.all(16),
                duration: const Duration(seconds: 2),
              );
              Get.toNamed('/login');
            },
            child: const Icon(Icons.shopping_cart_outlined,
                color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          GestureDetector(
            onTap: () => Get.toNamed('/login'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: primaryRed,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('Se connecter',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  // ── Sidebar ───────────────────────────────────────────────────────────────
  Widget _buildSidebar() {
    return Container(
      color: primaryDark,
      child: Column(
        children: [
          _buildUserHeader(),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  _menuItem(Icons.home_outlined,          'Accueil',       '/home'),
                  _menuItem(Icons.category_outlined,      'Catalogue',     '/catalogue'),
                  _menuItem(Icons.shopping_cart_outlined, 'Mon panier',    '/cart', isBadge: true),
                  _menuItem(Icons.receipt_long_outlined,  'Mes commandes', '/orders', showPendingBadge: true),
                  _menuItem(Icons.favorite_outline,       'Favoris',       '/wishlist'),
                  _menuItem(Icons.person_outline,         'Mon profil',    '/profile'),

                  // ── Section admin ─────────────────────────────────────
                  if (Get.isRegistered<UserController>())
                    GetBuilder<UserController>(
                      builder: (userCtrl) {
                        final role    = userCtrl.user.value?.role ?? '';
                        final isAdmin = role == 'ADMIN' ||
                            role == 'SUPER_ADMIN' ||
                            role == 'MANAGER';
                        if (!isAdmin) return const SizedBox();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
                              child: Text('ADMINISTRATION',
                                  style: TextStyle(
                                      color:         Colors.white30,
                                      fontSize:      10,
                                      letterSpacing: 1.5,
                                      fontWeight:    FontWeight.w600)),
                            ),
                            _menuItem(Icons.add_circle_outline,    'Ajouter produit',  '/admin/products/add'),
                            _menuItem(Icons.shopping_bag_outlined, 'Gérer produits',   '/admin/products'),
                           _menuItem(Icons.category_outlined,     'Gérer catégorie', '/admin/categories'),
                           _menuItem(Icons.local_offer_outlined,  'Codes promo',      '/admin/promo'),
                          ],
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              border: Border(
                  top: BorderSide(color: Colors.white12, width: 0.5)),
            ),
            child: _menuItem(Icons.logout, 'Déconnexion', null,
                isLogout: true),
          ),
        ],
      ),
    );
  }

  // ── User header ───────────────────────────────────────────────────────────
  Widget _buildUserHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        border: Border(
            bottom: BorderSide(color: Colors.white12, width: 0.5)),
      ),
      child: Get.isRegistered<UserController>()
          ? Obx(() {
              final user     = Get.find<UserController>().user.value;
              final initials = user != null
                  ? '${user.firstName.isNotEmpty ? user.firstName[0] : ''}${user.lastName.isNotEmpty ? user.lastName[0] : ''}'
                      .toUpperCase()
                  : '?';
              return Row(
                children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: primaryRed,
                        border: Border.all(
                            color: Colors.white24, width: 1.5)),
                    child: Center(
                      child: Text(initials,
                          style: const TextStyle(
                              color:      Colors.white,
                              fontSize:   16,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user != null
                              ? '${user.firstName} ${user.lastName}'
                              : 'Mon compte',
                          style: const TextStyle(
                              color:      Colors.white,
                              fontSize:   13,
                              fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (user?.role != null)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color:        Colors.white12,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(user!.role,
                                style: const TextStyle(
                                    color:         Colors.white70,
                                    fontSize:      9,
                                    fontWeight:    FontWeight.w600,
                                    letterSpacing: 1)),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            })
          : const SizedBox(),
    );
  }

  // ── Menu item ─────────────────────────────────────────────────────────────
  Widget _menuItem(
    IconData icon,
    String label,
    String? route, {
    bool     isBadge  = false,
    bool     isLogout = false,
    bool     showPendingBadge = false,
    Object?  arguments,
  }) {
    final currentRoute = Get.currentRoute;
    final isActive     = route != null && currentRoute == route;

    return _HoverMenuItem(
      icon:     icon,
      label:    label,
      isActive: isActive,
      isLogout: isLogout,
      isBadge:  isBadge,
      trailingWidget: showPendingBadge ? const _PendingOrdersBadge() : null,
      onTap: () {
        if (isLogout) {
          _confirmLogout();
          return;
        }
        if (route != null) {
          Get.toNamed(route, arguments: arguments);
        }
      },
    );
  }

  // ── Logout ────────────────────────────────────────────────────────────────
  void _confirmLogout() {
    Get.dialog(AlertDialog(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12)),
      title: const Text('Déconnexion',
          style: TextStyle(
              color:      Color(0xFF0D1B3E),
              fontSize:   16,
              fontWeight: FontWeight.w700)),
      content: const Text(
          'Voulez-vous vraiment vous déconnecter ?',
          style: TextStyle(fontSize: 13)),
      actionsPadding: const EdgeInsets.fromLTRB(0, 0, 16, 12),
      actions: [
        GestureDetector(
          onTap: () => Get.back(),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text('Annuler',
                style: TextStyle(color: Colors.grey, fontSize: 14)),
          ),
        ),
        GestureDetector(
          onTap: () async {
            Get.back();
            final prefs = await SharedPreferences.getInstance();
            await prefs.remove('access_token');
            if (Get.isRegistered<CartController>()) {
              Get.find<CartController>().cart.value = null;
            }
            // ── Essentiel : déclenche la réactivité de Obx dans build() ──
            if (Get.isRegistered<UserController>()) {
              Get.find<UserController>().user.value = null;
            }
            Get.offAllNamed('/home');
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: primaryRed,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text('Se déconnecter',
                style: TextStyle(color: Colors.white, fontSize: 14)),
          ),
        ),
      ],
    ));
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
    .length;        if (mounted) setState(() => _pendingCount = count);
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

// ── Menu item (survol retiré, cause du bug mouse_tracker) ────────────────────

class _HoverMenuItem extends StatefulWidget {
  final IconData     icon;
  final String       label;
  final bool         isActive;
  final bool         isLogout;
  final bool         isBadge;
  final Widget?      trailingWidget;
  final VoidCallback onTap;

  const _HoverMenuItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.isLogout,
    required this.isBadge,
    this.trailingWidget,
    required this.onTap,
  });

  @override
  State<_HoverMenuItem> createState() => _HoverMenuItemState();
}

class _HoverMenuItemState extends State<_HoverMenuItem> {
  static const Color primaryRed = Color(0xFFE30613);

  @override
  Widget build(BuildContext context) {
    final color = widget.isLogout
        ? Colors.white54
        : widget.isActive
            ? Colors.white
            : Colors.white60;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap:    widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          border: widget.isActive
              ? const Border(
                  left: BorderSide(color: primaryRed, width: 3))
              : null,
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin:   const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
          padding:  const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
            color: widget.isActive
                ? primaryRed.withOpacity(0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(widget.icon, color: color, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(widget.label,
                    style: TextStyle(
                        color:      color,
                        fontSize:   13,
                        fontWeight: widget.isActive
                            ? FontWeight.w600
                            : FontWeight.normal)),
              ),
              if (widget.isBadge && Get.isRegistered<CartController>())
                Obx(() {
                  final count = Get.find<CartController>().itemCount;
                  if (count == 0) return const SizedBox();
                  return Container(
                    width: 18, height: 18,
                    decoration: const BoxDecoration(
                        color: primaryRed, shape: BoxShape.circle),
                    child: Center(
                      child: Text('$count',
                          style: const TextStyle(
                              color:      Colors.white,
                              fontSize:   9,
                              fontWeight: FontWeight.w700)),
                    ),
                  );
                }),
              if (widget.trailingWidget != null) widget.trailingWidget!,
            ],
          ),
        ),
      ),
    );
  }
}