import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: _sidebarOpen ? 260 : 0,
              child: _sidebarOpen ? _buildSidebar() : const SizedBox(),
            ),
            Expanded(
              child: Column(
                children: [
                  _buildTopBar(),
                  Expanded(child: widget.child),
                ],
              ),
            ),
          ],
        ),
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
                  _menuItem(Icons.receipt_long_outlined,  'Mes commandes', '/orders'),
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
                            _menuItem(Icons.list_alt_outlined,     'Toutes commandes', '/orders',
                                arguments: {'isAdmin': true}),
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
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text('Annuler',
              style: TextStyle(color: Colors.grey)),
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
              style: TextStyle(color: Colors.white)),
        ),
      ],
    ));
  }
}

// ── Hover menu item ───────────────────────────────────────────────────────────

class _HoverMenuItem extends StatefulWidget {
  final IconData     icon;
  final String       label;
  final bool         isActive;
  final bool         isLogout;
  final bool         isBadge;
  final VoidCallback onTap;

  const _HoverMenuItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.isLogout,
    required this.isBadge,
    required this.onTap,
  });

  @override
  State<_HoverMenuItem> createState() => _HoverMenuItemState();
}

class _HoverMenuItemState extends State<_HoverMenuItem> {
  static const Color primaryRed = Color(0xFFE30613);

  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.isLogout
        ? Colors.white54
        : widget.isActive || _hovered
            ? Colors.white
            : Colors.white60;

    return MouseRegion(
      cursor:  SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap:    widget.onTap,
        child: Container(
          decoration: BoxDecoration(
            border: widget.isActive
                ? const Border(
                    left: BorderSide(color: primaryRed, width: 3))
                : _hovered
                    ? const Border(
                        left: BorderSide(color: Colors.white38, width: 3))
                    : null,
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin:   const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
            padding:  const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
            decoration: BoxDecoration(
              color: widget.isActive
                  ? primaryRed.withOpacity(0.15)
                  : _hovered
                      ? Colors.white.withOpacity(0.12)
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                AnimatedScale(
                  scale:    _hovered && !widget.isActive ? 1.1 : 1.0,
                  duration: const Duration(milliseconds: 150),
                  child:    Icon(widget.icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(widget.label,
                      style: TextStyle(
                          color:      color,
                          fontSize:   13,
                          fontWeight: widget.isActive || _hovered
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}