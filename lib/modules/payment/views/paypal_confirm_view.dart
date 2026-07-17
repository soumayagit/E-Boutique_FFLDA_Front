import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PaypalConfirmView extends StatefulWidget {
  const PaypalConfirmView({super.key});

  @override
  State<PaypalConfirmView> createState() => _PaypalConfirmViewState();
}

class _PaypalConfirmViewState extends State<PaypalConfirmView> {
  bool isLoading = false;

  @override
  Widget build(BuildContext context) {
    final args    = Get.arguments as Map<String, dynamic>?;
    final amount  = args?['amount']  ?? 257.00;
    final orderId = args?['orderId'] ?? 'order-001';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF003087),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text('PayPal',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE0E0E0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Compte connecté
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F7FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36, height: 36,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF003087),
                              ),
                              child: const Center(
                                child: Text('SS',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text('Soumaya Slim',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF003087))),
                                Text('buyer@sandbox.paypal.com',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey)),
                              ],
                            ),
                            const Spacer(),
                            const Icon(Icons.check_circle,
                                color: Color(0xFF1D9E75), size: 18),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      const Text('Récapitulatif de la commande',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF002C8C))),
                      const SizedBox(height: 12),

                      // Détails
                      _detailRow('Marchand', 'E-Boutique FFLDA'),
                      _detailRow('Commande', '#${orderId.toString().substring(0, 8).toUpperCase()}'),
                      _detailRow('Mode de paiement', 'Compte PayPal'),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total à payer',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF002C8C))),
                          Text('${amount.toStringAsFixed(2)} €',
                              style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF002C8C))),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Bouton confirmer
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFC439),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24)),
                          ),
                        onPressed: () async {
  setState(() => isLoading = true);
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');

    final response = await http.post(
      Uri.parse('https://api.boutique-fflda.fr/api/v1/payment/paypal/capture/$orderId'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    setState(() => isLoading = false);

    if (response.statusCode == 200 || response.statusCode == 201) {
  Get.offAllNamed('/payment-success', arguments: {'orderId': orderId});
    } else {
      Get.snackbar('Erreur', 'Le paiement n\'a pas pu être confirmé',
          backgroundColor: const Color(0xFFE30613),
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP);
    }
  } catch (e) {
    setState(() => isLoading = false);
    Get.snackbar('Erreur', 'Erreur de connexion',
        snackPosition: SnackPosition.TOP);
  }
},
                          child: isLoading
                              ? const SizedBox(
                                  width: 20, height: 20,
                                  child: CircularProgressIndicator(
                                      color: Color(0xFF003087),
                                      strokeWidth: 2))
                              : const Text('Confirmer le paiement',
                                  style: TextStyle(
                                      color: Color(0xFF003087),
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600)),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Bouton annuler
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                                color: Color(0xFFCCCCCC)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24)),
                          ),
                          onPressed: () =>
                              Get.offAllNamed('/payment-cancel'),
                          child: const Text('Annuler',
                              style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 14)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.lock_outline, size: 14, color: Colors.grey),
                    SizedBox(width: 4),
                    Text('Paiement sécurisé · Chiffrement SSL 256-bit',
                        style: TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 13, color: Colors.grey)),
          Text(value,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF333333))),
        ],
      ),
    );
  }
}