import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/cart_controller.dart';
import '../models/cart_model.dart';

class CartPage extends GetView<CartController> {
  const CartPage({super.key});

  static const Color primaryDark = Color(0xFF0D1B3E);
  static const Color primaryRed  = Color(0xFFE30613);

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
                        Text(controller.error.value,
                            style: const TextStyle(color: Colors.grey)),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: controller.loadCart,
                          style: ElevatedButton.styleFrom(
                              backgroundColor: primaryDark),
                          child: const Text('Réessayer',
                              style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );
                }
                final cart = controller.cart.value;
                if (cart == null || cart.items.isEmpty) {
                  return _buildEmptyCart();
                }
                return _buildCart(cart);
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
            onTap: () => Get.back(),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text('Mon panier',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700)),
          ),
          Obx(() {
            final count = controller.itemCount;
            if (count == 0) return const SizedBox();
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('$count article${count > 1 ? 's' : ''}',
                  style: const TextStyle(color: Colors.white, fontSize: 12)),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text('Votre panier est vide',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey)),
          const SizedBox(height: 8),
          Text('Ajoutez des produits pour commencer',
              style: TextStyle(fontSize: 14, color: Colors.grey[400])),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Get.offAllNamed('/home'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryDark,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Continuer mes achats',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
Widget _buildCart(CartModel cart) {
  return SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Center( // ← ajouter
      child: ConstrainedBox( // ← ajouter
        constraints: const BoxConstraints(maxWidth: 800), // ← largeur max
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...cart.items.map((item) => _buildCartItem(item)),
            const SizedBox(height: 8),
            _buildSummary(cart),
            const SizedBox(height: 12),
            _buildCheckoutButton(),
            const SizedBox(height: 8),
            _buildClearButton(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildCartItem(CartItemModel item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF0F0F0)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: item.product.imageUrl != null
                ? Image.network(item.product.imageUrl!,
                    width: 60, height: 60, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _imagePlaceholder())
                : _imagePlaceholder(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.product.name,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: primaryDark),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(
                  item.variant != null
                      ? '${item.product.price.toStringAsFixed(2)} € · Taille ${item.variant!.size}'
                      : '${item.product.price.toStringAsFixed(2)} €',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _buildQuantityControl(item),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${item.subtotal.toStringAsFixed(2)} €',
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: primaryRed)),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: () => controller.removeItem(item.id),
                child: const Icon(Icons.delete_outline,
                    color: Color(0xFFA32D2D), size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: 60, height: 60,
      color: const Color(0xFFEEF1F8),
      child: const Icon(Icons.photo_outlined, color: Colors.grey, size: 24),
    );
  }

  Widget _buildQuantityControl(CartItemModel item) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE0E0E0)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: item.quantity > 1
                ? () => controller.updateQuantity(item.id, item.quantity - 1)
                : null,
            child: Container(
              width: 30, height: 30,
              alignment: Alignment.center,
              child: Icon(Icons.remove,
                  size: 16,
                  color: item.quantity > 1 ? primaryDark : Colors.grey[300]),
            ),
          ),
          SizedBox(
            width: 30,
            child: Text('${item.quantity}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: primaryDark)),
          ),
          GestureDetector(
            onTap: () => controller.updateQuantity(item.id, item.quantity + 1),
            child: Container(
              width: 30, height: 30,
              alignment: Alignment.center,
              child: const Icon(Icons.add, size: 16, color: primaryDark),
            ),
          ),
        ],
      ),
    );
  }

Widget _buildSummary(CartModel cart) {
  final totalTVA = cart.totalWithShipping * 0.20 / 1.20;

  return Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFF0F0F0)),
    ),
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Sous-total',
                style: TextStyle(
                    fontSize: 15, color: Colors.grey)),
            Text('${cart.total.toStringAsFixed(2)} €',
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: primaryDark)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Livraison',
                style: TextStyle(fontSize: 15, color: Colors.grey)),
            Text('${cart.shippingCost.toStringAsFixed(2)} €',
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: primaryDark)),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Divider(height: 1, thickness: 0.5),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Total TTC',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: primaryDark)),
            Text('${cart.totalWithShipping.toStringAsFixed(2)} €',
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: primaryRed)),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
              horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FA),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'dont TVA 20% : ${totalTVA.toStringAsFixed(2)} €',
            style: const TextStyle(
                fontSize: 13,
                color: Colors.grey,
                fontStyle: FontStyle.italic),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
  );
}

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 14, color: Colors.grey)),
        Text(value,
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: primaryDark)),
      ],
    );
  }

Widget _buildCheckoutButton() {
  return SizedBox(
    width: double.infinity,
    height: 52,
    child: ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: () => Get.toNamed('/checkout'), // ← arrow function, pas de bloc {}
      icon: const Icon(Icons.credit_card, color: Colors.white, size: 20),
      label: const Text('Passer la commande',
          style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700)),
    ),
  );
}

  Widget _buildClearButton() {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFA32D2D)),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: () => Get.dialog(
          AlertDialog(
            title: const Text('Vider le panier'),
            content:
                const Text('Supprimer tous les articles du panier ?'),
            actions: [
              TextButton(
                  onPressed: () => Get.back(),
                  child: const Text('Annuler')),
              TextButton(
                onPressed: () {
                  Get.back();
                  controller.clearCart();
                },
                child: const Text('Vider',
                    style: TextStyle(color: Color(0xFFA32D2D))),
              ),
            ],
          ),
        ),
        icon: const Icon(Icons.delete_sweep_outlined,
            color: Color(0xFFA32D2D), size: 18),
        label: const Text('Vider le panier',
            style: TextStyle(
                color: Color(0xFFA32D2D), fontSize: 13)),
      ),
    );
  }
}