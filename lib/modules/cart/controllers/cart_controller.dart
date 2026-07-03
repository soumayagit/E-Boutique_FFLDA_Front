import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/cart_model.dart';
const String kApiBaseUrl = 'http://localhost:3000/api/v1';

class CartController extends GetxController {
  final cart      = Rxn<CartModel>();
  final isLoading = false.obs;
  final error     = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadCart();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  Future<Map<String, String>> _headers() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

 Future<void> loadCart() async {
  isLoading.value = true;
  error.value     = '';
  try {
    final token = await _getToken();
    
    // Si pas de token → pas connecté, panier vide local
    if (token == null) {
      cart.value  = null;
      isLoading.value = false;
      return;
    }

    final response = await http.get(
      Uri.parse('$kApiBaseUrl/cart'),
      headers: {
        'Content-Type':  'application/json',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      cart.value = CartModel.fromJson(jsonDecode(response.body));
    } else if (response.statusCode == 401) {
      // Token expiré → ne pas afficher d'erreur, juste vider local
      cart.value = null;
    } else {
      error.value = 'Impossible de charger le panier';
    }
  } catch (e) {
    error.value = 'Erreur de connexion';
  } finally {
    isLoading.value = false;
  }
}
  Future<void> addItem(String productId, int quantity, {String? variantId}) async {
    try {
      final response = await http.post(
        Uri.parse('$kApiBaseUrl/cart/items'),
        headers: await _headers(),
        body: jsonEncode({
          'productId': productId,
          'quantity':  quantity,
          if (variantId != null) 'variantId': variantId,
        }),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        cart.value = CartModel.fromJson(jsonDecode(response.body));
        Get.snackbar(
          'Panier', 'Article ajouté au panier',
          backgroundColor: const Color(0xFF1D9E75),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        );
      } else {
        final body = jsonDecode(response.body);
        Get.snackbar(
          'Erreur', body['message'] ?? 'Impossible d\'ajouter l\'article',
          backgroundColor: const Color(0xFFE30613),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
        );
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Erreur de connexion',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16));
    }
  }

  Future<void> updateQuantity(String itemId, int quantity) async {
    try {
      final response = await http.put(
        Uri.parse('$kApiBaseUrl/cart/items/$itemId'),
        headers: await _headers(),
        body: jsonEncode({'quantity': quantity}),
      );
      if (response.statusCode == 200) {
        cart.value = CartModel.fromJson(jsonDecode(response.body));
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Impossible de modifier la quantité',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16));
    }
  }

  Future<void> removeItem(String itemId) async {
    try {
      final response = await http.delete(
        Uri.parse('$kApiBaseUrl/cart/items/$itemId'),
        headers: await _headers(),
      );
      if (response.statusCode == 200) {
        cart.value = CartModel.fromJson(jsonDecode(response.body));
        Get.snackbar('Panier', 'Article supprimé',
            snackPosition: SnackPosition.BOTTOM,
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2));
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Impossible de supprimer l\'article',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16));
    }
  }

  Future<void> clearCart() async {
    try {
      final response = await http.delete(
        Uri.parse('$kApiBaseUrl/cart'),
        headers: await _headers(),
      );
      if (response.statusCode == 200) {
        cart.value = CartModel.fromJson(jsonDecode(response.body));
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Impossible de vider le panier',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16));
    }
  }

  int get itemCount => cart.value?.itemCount ?? 0;

  // ── Détection commande sur-mesure (tapis) ──────────────────────
  // Vrai si au moins un article du panier a des dimensions ou un plan
  // uploadé : ces commandes doivent être validées/chiffrées par un admin
  // avant que le client puisse accéder au paiement.
  bool get requiresValidation {
    final items = cart.value?.items ?? [];
    return items.any((item) =>
        item.longueur != null ||
        item.largeur != null ||
        item.epaisseur != null ||
        item.planFileUrl != null);
  }
}