import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/payment_service.dart';

class PaymentController extends GetxController {
  final PaymentService _paymentService = PaymentService();

  final isLoading      = false.obs;
  final paymentSuccess = false.obs;

  // ── Stripe ────────────────────────────────────────────────────────────────

  Future<void> processStripePayment({
    required double amount,
    required String orderId,
  }) async {
    try {
      isLoading.value = true;

      final clientSecret = await _paymentService.createPaymentIntent(
        amount:  amount,
        orderId: orderId,
      );

      // Web → pas de Payment Sheet disponible
      // On simule le succès pour l'instant (Stripe Checkout en V2)
      paymentSuccess.value = true;
      Get.snackbar(
        '✅ Stripe',
        'clientSecret récupéré — intégration Checkout web en V2',
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );

    } catch (e) {
      Get.snackbar(
        '❌ Erreur Stripe',
        e.toString(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // ── PayPal ────────────────────────────────────────────────────────────────

  Future<void> processPaypalPayment({
    required double amount,
    required String orderId,
  }) async {
    try {
      isLoading.value = true;

      final result = await _paymentService.createPaypalOrder(
        amount:  amount,
        orderId: orderId,
      );

      // Mode simulé → confirmation directe
      if (result['simulated'] == true) {
        paymentSuccess.value = true;
        Get.snackbar(
          '🔶 PayPal Simulé',
          'Paiement PayPal simulé — Sandbox V2',
          backgroundColor: const Color(0xFF003087),
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
        Get.toNamed('/payment-success');
        return;
      }

      // Mode réel → redirection vers PayPal
      final approvalUrl = result['approvalUrl'] as String?;
      if (approvalUrl != null) {
        html.window.location.href = approvalUrl;
      } else {
        throw Exception('URL PayPal manquante');
      }

    } catch (e) {
      Get.snackbar(
        '❌ Erreur PayPal',
        e.toString(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // ── Paiement à la livraison ───────────────────────────────────────────────

  Future<void> processCodPayment() async {
    paymentSuccess.value = true;
    Get.snackbar(
      '✅ Commande confirmée',
      'Vous paierez à la réception',
      backgroundColor: Colors.green,
      colorText: Colors.white,
    );
    Get.toNamed('/payment-success');
  }
}