import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/stripe_config.dart';

class PaymentService {

  // ── Stripe ────────────────────────────────────────────────────────────────

  Future<String> createPaymentIntent({
    required double amount,
    required String orderId,
  }) async {
    final response = await http.post(
      Uri.parse('${StripeConfig.baseUrl}/payment/create-intent'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'amount':   amount,
        'currency': 'eur',
        'orderId':  orderId,
      }),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Erreur Stripe: ${response.body}');
    }

    final data = jsonDecode(response.body);
    return data['clientSecret'] as String;
  }

  // ── PayPal ────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> createPaypalOrder({
    required double amount,
    required String orderId,
  }) async {
    final response = await http.post(
      Uri.parse('${StripeConfig.baseUrl}/payment/paypal/create-order'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'amount':   amount,
        'currency': 'EUR',
        'orderId':  orderId,
      }),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Erreur PayPal: ${response.body}');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> capturePaypalOrder({
    required String paypalOrderId,
  }) async {
    final response = await http.post(
      Uri.parse(
          '${StripeConfig.baseUrl}/payment/paypal/capture/$paypalOrderId'),
      headers: {'Content-Type': 'application/json'},
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Erreur capture PayPal: ${response.body}');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}