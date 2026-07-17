import 'dart:convert';
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String kInvoiceApiUrl = 'https://api.boutique-fflda.fr/api/v1';

class PaymentSuccessView extends StatelessWidget {
  const PaymentSuccessView({super.key});

  Future<void> _downloadInvoice(String orderId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');

      final response = await http.get(
        Uri.parse('$kInvoiceApiUrl/orders/$orderId/invoice'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final blob   = html.Blob([response.bodyBytes], 'application/pdf');
        final url    = html.Url.createObjectUrlFromBlob(blob);
        final anchor = html.AnchorElement(href: url)
          ..setAttribute('download',
              'facture-${orderId.substring(0, 8).toUpperCase()}.pdf')
          ..click();
        html.Url.revokeObjectUrl(url);
      } else {
        Get.snackbar('Erreur', 'Impossible de télécharger la facture',
            backgroundColor: const Color(0xFFE30613),
            colorText:       Colors.white,
            snackPosition:   SnackPosition.TOP);
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Erreur de connexion',
          snackPosition: SnackPosition.TOP);
    }
  }

  @override
  Widget build(BuildContext context) {
    final args    = Get.arguments as Map<String, dynamic>?;
    final orderId = args?['orderId'] as String?;

    return Scaffold(
      backgroundColor: const Color(0xFF0D1B3E),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFE1F5EE),
              ),
              child: const Icon(Icons.check,
                  color: Color(0xFF085041), size: 40),
            ),
            const SizedBox(height: 20),
            const Text('Paiement réussi !',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            const Text('Votre commande a été confirmée',
                style: TextStyle(color: Colors.white60, fontSize: 14)),
            const SizedBox(height: 32),
            if (orderId != null)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF1D9E75)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => _downloadInvoice(orderId),
                icon: const Icon(Icons.download_outlined,
                    color: Color(0xFF1D9E75), size: 20),
                label: const Text('Télécharger la facture',
                    style: TextStyle(
                        color:      Color(0xFF1D9E75),
                        fontSize:   15,
                        fontWeight: FontWeight.w600)),
              ),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE30613),
                padding: const EdgeInsets.symmetric(
                    horizontal: 40, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () =>
                  Get.offAllNamed('/home', arguments: {'openDrawer': true}),
              child: const Text('Retour à la boutique',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}