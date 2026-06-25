// ── IMPORTS EN HAUT ───────────────────────────────────────────────────────────
import 'dart:html' as html;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/order_model.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart'; // ← ajoute cette ligne

const String kCheckoutApiUrl = 'http://localhost:3000/api/v1';

// ── Modèles ───────────────────────────────────────────────────────────────────



// ── Enum méthode de paiement ──────────────────────────────────────────────────

enum PaymentMethod { card, paypal, cod }

// ── Controller ────────────────────────────────────────────────────────────────

class CheckoutController extends GetxController {
  bool _orderCreated = false; // ← ajout

  final step          = 1.obs;
  final isLoading     = false.obs;
  final error         = ''.obs;
  final order         = Rxn<OrderModel>();
  final paymentMethod = PaymentMethod.card.obs;

  final firstNameCtrl  = TextEditingController();
  final lastNameCtrl   = TextEditingController();
  final addressCtrl    = TextEditingController();
  final cityCtrl       = TextEditingController();
  final postalCodeCtrl = TextEditingController();
  final phoneCtrl      = TextEditingController();
  final notesCtrl      = TextEditingController();
  final cardNumberCtrl = TextEditingController();
  final expirationCtrl = TextEditingController();
  final cvvCtrl        = TextEditingController();

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  bool validateAddress() {
    if (firstNameCtrl.text.trim().isEmpty ||
        lastNameCtrl.text.trim().isEmpty  ||
        addressCtrl.text.trim().isEmpty   ||
        cityCtrl.text.trim().isEmpty      ||
        postalCodeCtrl.text.trim().isEmpty) {
      error.value = 'Veuillez remplir tous les champs obligatoires';
      return false;
    }
    final postalRegex = RegExp(r'^\d{5}$');
    if (!postalRegex.hasMatch(postalCodeCtrl.text.trim())) {
      error.value = 'Code postal invalide (5 chiffres)';
      return false;
    }
    if (phoneCtrl.text.trim().isNotEmpty) {
      final phoneRegex = RegExp(r'^(\+33|0)[1-9](\d{8})$');
      if (!phoneRegex.hasMatch(
          phoneCtrl.text.trim().replaceAll(' ', ''))) {
        error.value = 'Numéro invalide (ex: +33612345678 ou 0612345678)';
        return false;
      }
    }
    error.value = '';
    return true;
  }

  void goToPayment() {
    if (validateAddress()) step.value = 2;
  }
void goBack() {
  _orderCreated = false;
  if (step.value == 3) {
    Get.offAllNamed('/home');
  } else if (step.value == 2) {
    step.value = 1; // ← retour à l'étape adresse
  } else {
    // Étape 1 → retour au panier
    Get.offAllNamed('/cart');
  }
}

  String get payBtnLabel {
    switch (paymentMethod.value) {
      case PaymentMethod.paypal: return 'Continuer vers PayPal';
      case PaymentMethod.cod:    return 'Confirmer la commande';
      default:                   return 'Confirmer la commande';
    }
  }

  Future<void> placeOrder() async {
    switch (paymentMethod.value) {
      case PaymentMethod.paypal:
        await _processPaypalOrder();
        break;
      case PaymentMethod.card:
      case PaymentMethod.cod:
      default:
        await _processNormalOrder();
        break;
    }
  }

Future<void> _processPaypalOrder() async {
  // Protection double clic
  if (_orderCreated) {
    step.value = 3;
    return;
  }
  
  isLoading.value = true;
  error.value     = '';
  try {
    final token = await _getToken();

    final orderResponse = await http.post(
      Uri.parse('$kCheckoutApiUrl/orders'),
      headers: {
        'Content-Type':  'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'firstName':     'Client',
        'lastName':      'Test',
        'address':       'Adresse test',
        'city':          'Paris',
        'postalCode':    '75001',
        'paymentMethod': 'paypal',
      }),
    );

    if (orderResponse.statusCode != 200 &&
        orderResponse.statusCode != 201) {
      final body  = jsonDecode(orderResponse.body);
      error.value = body['message'] is List
          ? (body['message'] as List).join(', ')
          : body['message'] ?? 'Erreur commande';
      return;
    }

    _orderCreated = true; // ← marque comme créée
    order.value = OrderModel.fromJson(jsonDecode(orderResponse.body));

    final paypalResponse = await http.post(
      Uri.parse('$kCheckoutApiUrl/payment/paypal/create-order'),
      headers: {
        'Content-Type':  'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'amount':   order.value!.total,
        'currency': 'EUR',
        'orderId':  order.value!.id,
      }),
    );

    if (paypalResponse.statusCode != 200 &&
        paypalResponse.statusCode != 201) {
      error.value = 'Erreur PayPal: ${paypalResponse.body}';
      return;
    }

    final paypalData =
        jsonDecode(paypalResponse.body) as Map<String, dynamic>;

    if (paypalData['simulated'] == true) {
     Get.toNamed('/paypal-login', arguments: {
    'amount':  order.value!.total,
    'orderId': order.value!.id,
  });
  return;
    }

    final approvalUrl = paypalData['approvalUrl'] as String?;
    if (approvalUrl != null) {
      html.window.location.href = approvalUrl;
    }

  } catch (e) {
    error.value = 'Erreur: $e';
  } finally {
    isLoading.value = false;
  }
}
Future<void> _processNormalOrder() async {
  if (_orderCreated) {
    step.value = 3;
    return;
  }

  isLoading.value = true;
  error.value     = '';

  try {
    final token = await _getToken();

    // 1. Crée la commande en DB
    final response = await http.post(
      Uri.parse('$kCheckoutApiUrl/orders'),
      headers: {
        'Content-Type':  'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'firstName':     firstNameCtrl.text.trim().isEmpty ? 'Client' : firstNameCtrl.text.trim(),
        'lastName':      lastNameCtrl.text.trim().isEmpty ? 'Test' : lastNameCtrl.text.trim(),
        'address':       addressCtrl.text.trim().isEmpty ? 'Adresse test' : addressCtrl.text.trim(),
        'city':          cityCtrl.text.trim().isEmpty ? 'Paris' : cityCtrl.text.trim(),
        'postalCode':    postalCodeCtrl.text.trim().isEmpty ? '75001' : postalCodeCtrl.text.trim(),
        'phone':         phoneCtrl.text.trim(),
        'notes':         notesCtrl.text.trim(),
        'paymentMethod': paymentMethod.value.name,
      }),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      final body  = jsonDecode(response.body);
      error.value = body['message'] is List
          ? (body['message'] as List).join(', ')
          : body['message'] ?? 'Erreur commande';
      return;
    }

    _orderCreated = true;
    order.value   = OrderModel.fromJson(jsonDecode(response.body));

    // 2. Selon méthode
    if (paymentMethod.value == PaymentMethod.card) {
      await _processStripeCheckout();
    } else {
      // COD → confirmation directe
      step.value = 3;
    }

  } catch (e) {
    error.value = 'Erreur: $e';
  } finally {
    isLoading.value = false;
  }
}

// ── Stripe Checkout (Web + Android + iOS) ────────────────────────────────────

Future<void> _processStripeCheckout() async {
  try {
    final token = await _getToken();

    // 1. Crée la session Checkout
    final response = await http.post(
      Uri.parse('$kCheckoutApiUrl/payment/create-checkout-session'),
      headers: {
        'Content-Type':  'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'amount':   order.value!.total,
        'currency': 'eur',
        'orderId':  order.value!.id,
      }),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      error.value = 'Erreur création session Stripe';
      return;
    }

    final data = jsonDecode(response.body);
    final url  = data['url'] as String?;

    if (url == null) {
      error.value = 'URL Stripe manquante';
      return;
    }

    // 2. Redirection selon plateforme
    if (kIsWeb) {
      // Web → redirection directe
      html.window.location.href = url;
    } else {
      // Android/iOS → ouvre dans le navigateur externe
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      } else {
        error.value = 'Impossible d\'ouvrir Stripe';
      }
    }

  } catch (e) {
    error.value = 'Erreur Stripe: $e';
  }
}

  @override
  void onClose() {
    firstNameCtrl.dispose();
    lastNameCtrl.dispose();
    addressCtrl.dispose();
    cityCtrl.dispose();
    postalCodeCtrl.dispose();
    phoneCtrl.dispose();
    notesCtrl.dispose();
    cardNumberCtrl.dispose();
    expirationCtrl.dispose();
    cvvCtrl.dispose();
    super.onClose();
  }
}

// ── Page ─────────────────────────────────────────────────────────────────────

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static const Color primaryDark  = Color(0xFF0D1B3E);
  static const Color primaryRed   = Color(0xFFE30613);
  static const Color primaryBlue  = Color(0xFF185FA5);
  static const Color primaryAmber = Color(0xFFBA7517);

  late final CheckoutController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(CheckoutController());
  }

  @override
  void dispose() {
    Get.delete<CheckoutController>(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Obx(() => _buildStepIndicator(controller.step.value)),
            Expanded(
              child: Obx(() {
                switch (controller.step.value) {
                  case 2:  return _buildPaymentStep(context);
                  case 3:  return _buildConfirmationStep();
                  default: return _buildAddressStep(context);
                }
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
          onTap: controller.goBack, // ← vérifie que c'est bien là
          child: const Icon(Icons.arrow_back,
              color: Colors.white, size: 22),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Text('Finaliser la commande',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
}

  Widget _buildStepIndicator(int currentStep) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      child: Row(
        children: [
          _buildStepDot(1, 'Adresse', currentStep),
          _buildStepLine(currentStep >= 2),
          _buildStepDot(2, 'Paiement', currentStep),
          _buildStepLine(currentStep >= 3),
          _buildStepDot(3, 'Confirmation', currentStep),
        ],
      ),
    );
  }

  Widget _buildStepDot(int step, String label, int currentStep) {
    final isActive = currentStep == step;
    final isDone   = currentStep > step;
    return Column(
      children: [
        Container(
          width: 32, height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDone
                ? const Color(0xFF1D9E75)
                : isActive ? primaryDark : const Color(0xFFF0F0F0),
          ),
          child: Center(
            child: isDone
                ? const Icon(Icons.check, color: Colors.white, size: 16)
                : Text('$step',
                    style: TextStyle(
                        color: isActive ? Colors.white : Colors.grey,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(height: 4),
        Text(label,
            style: TextStyle(
                fontSize: 11,
                color: isActive ? primaryDark : Colors.grey,
                fontWeight:
                    isActive ? FontWeight.w600 : FontWeight.normal)),
      ],
    );
  }

  Widget _buildStepLine(bool active) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 16),
        color: active
            ? const Color(0xFF1D9E75)
            : const Color(0xFFE0E0E0),
      ),
    );
  }

  Widget _buildAddressStep(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Column(
            children: [
              _buildSectionCard(
                icon:  Icons.location_on_outlined,
                title: 'Adresse de livraison',
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: _buildField(
                            'Prénom *', controller.firstNameCtrl, '')),
                        const SizedBox(width: 12),
                        Expanded(child: _buildField(
                            'Nom *', controller.lastNameCtrl, '')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildField('Adresse *', controller.addressCtrl, ''),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        SizedBox(
                          width: 130,
                          child: _buildField('Code postal *',
                              controller.postalCodeCtrl, ''),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: _buildField(
                            'Ville *', controller.cityCtrl, '')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildField('Téléphone', controller.phoneCtrl, '',
                        keyboardType: TextInputType.phone),
                    const SizedBox(height: 12),
                    _buildField('Notes (optionnel)', controller.notesCtrl,
                        'Laisser devant la porte...', maxLines: 2),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Obx(() => controller.error.value.isNotEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(controller.error.value,
                          style: const TextStyle(
                              color: primaryRed, fontSize: 13)),
                    )
                  : const SizedBox()),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryDark,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: controller.goToPayment,
                  icon: const Icon(Icons.arrow_forward,
                      color: Colors.white, size: 18),
                  label: const Text('Continuer vers le paiement',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentStep(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Column(
            children: [
              _buildSectionCard(
                icon:  Icons.credit_card_outlined,
                title: 'Paiement sécurisé',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8F9FA),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: const Color(0xFFE0E0E0)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: primaryDark.withOpacity(0.1),
                            ),
                            child: const Icon(Icons.person_outline,
                                color: primaryDark, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Titulaire de la carte',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey)),
                              const SizedBox(height: 3),
                              Text(
                                '${controller.firstNameCtrl.text.toUpperCase()} '
                                '${controller.lastNameCtrl.text.toUpperCase()}',
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: primaryDark,
                                    letterSpacing: 1),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Choisir une méthode',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey)),
                    const SizedBox(height: 8),
                    Obx(() => Column(
                      children: [
                        _buildPaymentMethodCard(
                          method:     PaymentMethod.card,
                          icon:       Icons.credit_card_outlined,
                          title:      'Carte bancaire',
                          subtitle:   'Visa, Mastercard · via Stripe',
                          isSelected: controller.paymentMethod.value ==
                              PaymentMethod.card,
                        ),
                        const SizedBox(height: 8),
                        _buildPaymentMethodCard(
                          method:     PaymentMethod.paypal,
                          icon:       Icons.account_balance_wallet_outlined,
                          title:      'PayPal',
                          subtitle:   'Compte ou carte PayPal',
                          isSelected: controller.paymentMethod.value ==
                              PaymentMethod.paypal,
                        ),
                        const SizedBox(height: 8),
                        _buildPaymentMethodCard(
                          method:     PaymentMethod.cod,
                          icon:       Icons.local_shipping_outlined,
                          title:      'Paiement à la livraison',
                          subtitle:   'Espèces à la réception',
                          isSelected: controller.paymentMethod.value ==
                              PaymentMethod.cod,
                        ),
                        const SizedBox(height: 16),
                        if (controller.paymentMethod.value ==
                            PaymentMethod.card)
                          _buildCardFields()
                        else if (controller.paymentMethod.value ==
                            PaymentMethod.paypal)
                          _buildPaypalInfo()
                        else
                          _buildCodInfo(),
                      ],
                    )),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Obx(() => controller.error.value.isNotEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(controller.error.value,
                          style: const TextStyle(
                              color: primaryRed, fontSize: 13)),
                    )
                  : const SizedBox()),
              Obx(() => SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryRed,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: controller.isLoading.value
                      ? null
                      : controller.placeOrder,
                  icon: controller.isLoading.value
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.lock_outline,
                          color: Colors.white, size: 18),
                  label: Text(
                    controller.isLoading.value
                        ? 'Traitement...'
                        : controller.payBtnLabel,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentMethodCard({
    required PaymentMethod method,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () => controller.paymentMethod.value = method,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryRed.withOpacity(0.04)
              : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? primaryRed : const Color(0xFFE0E0E0),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: isSelected
                    ? primaryRed.withOpacity(0.08)
                    : const Color(0xFFF0F2F5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon,
                  color: isSelected ? primaryRed : primaryDark,
                  size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? primaryRed : primaryDark)),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 11, color: Colors.grey)),
                ],
              ),
            ),
            Container(
              width: 18, height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? primaryRed : Colors.grey,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 8, height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: primaryRed,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
Widget _buildCardFields() {
  return Column(
    children: [
      // ── Nouveau message Stripe Checkout ──
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFE6F1FB),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: const Color(0xFF185FA5).withOpacity(0.3)),
        ),
        child: Row(
          children: const [
            Icon(Icons.lock_outline,
                color: Color(0xFF185FA5), size: 18),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Vous serez redirigé vers la page de paiement '
                'sécurisée Stripe pour finaliser votre commande.',
                style: TextStyle(
                    fontSize: 13, color: Color(0xFF185FA5)),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),

      // ── Logos cartes acceptées ──
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE0E0E0)),
        ),
        child: Row(
          children: const [
            Icon(Icons.credit_card_outlined,
                color: Color(0xFF0D1B3E), size: 20),
            SizedBox(width: 10),
            Text('Visa',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0D1B3E))),
            SizedBox(width: 10),
            Text('Mastercard',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0D1B3E))),
            SizedBox(width: 10),
            Text('American Express',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0D1B3E))),
            Spacer(),
            Icon(Icons.security_outlined,
                color: Color(0xFF1D9E75), size: 18),
            SizedBox(width: 4),
            Text('SSL',
                style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF1D9E75),
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    ],
  );
}

  Widget _buildPaypalInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F7FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: const Color(0xFF003087).withOpacity(0.2)),
      ),
      child: Column(
        children: const [
          Icon(Icons.account_balance_wallet_outlined,
              color: Color(0xFF003087), size: 40),
          SizedBox(height: 10),
          Text('Paiement via PayPal',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF003087))),
          SizedBox(height: 6),
          Text(
            'Tu seras redirigé vers PayPal pour finaliser\n'
            'ton paiement de façon sécurisée.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildCodInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Column(
        children: const [
          Icon(Icons.local_shipping_outlined,
              color: primaryDark, size: 40),
          SizedBox(height: 10),
          Text('Paiement à la livraison',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: primaryDark)),
          SizedBox(height: 6),
          Text(
            'Règlement en espèces directement au livreur\n'
            'lors de la réception de ta commande.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmationStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Column(
            children: [
              const SizedBox(height: 24),
              Container(
                width: 72, height: 72,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFE1F5EE),
                ),
                child: const Icon(Icons.check,
                    color: Color(0xFF085041), size: 36),
              ),
              const SizedBox(height: 16),
              const Text('Commande confirmée !',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: primaryDark)),
              const SizedBox(height: 8),
              Obx(() => Text(
                'N° ${controller.order.value?.id.substring(0, 8).toUpperCase() ?? ''}',
                style: const TextStyle(
                    fontSize: 14, color: Colors.grey),
              )),
              const SizedBox(height: 4),
              const Text(
                'Un email de confirmation vous a été envoyé',
                style: TextStyle(fontSize: 13, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Obx(() {
                final ord = controller.order.value;
                if (ord == null) return const SizedBox();
                final totalTVA = ord.total * 0.20 / 1.20;
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: const Color(0xFFF0F0F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Récapitulatif',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: primaryDark)),
                      const SizedBox(height: 14),
                      ...ord.items.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                item.size != null
                                    ? '${item.productName} (${item.size}) × ${item.quantity}'
                                    : '${item.productName} × ${item.quantity}',
                                style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey),
                              ),
                            ),
                            Text(
                                '${item.subtotal.toStringAsFixed(2)} €',
                                style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: primaryDark)),
                          ],
                        ),
                      )),
                      const Divider(height: 20, thickness: 0.5),
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Livraison',
                              style: TextStyle(
                                  fontSize: 14, color: Colors.grey)),
                          Text(
                              '${ord.shippingCost.toStringAsFixed(2)} €',
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: primaryDark)),
                        ],
                      ),
                      const Divider(height: 20, thickness: 0.5),
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total TTC',
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: primaryDark)),
                          Text('${ord.total.toStringAsFixed(2)} €',
                              style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: primaryRed)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'dont TVA 20% : ${totalTVA.toStringAsFixed(2)} €',
                          style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                              fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FA),
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: const Color(0xFFF0F0F0)),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.local_shipping_outlined,
                        color: primaryBlue, size: 20),
                    SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Livraison estimée',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: primaryDark)),
                        Text('2 à 4 jours ouvrés · Colissimo',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: primaryDark),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => Get.offAllNamed('/orders'),
                  icon: const Icon(Icons.receipt_long_outlined,
                      color: primaryDark, size: 20),
                  label: const Text('Voir mes commandes',
                      style: TextStyle(
                          color: primaryDark,
                          fontSize: 15,
                          fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryDark,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => Get.offAllNamed('/home'),
                  child: const Text('Retour à la boutique',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF0F0F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: primaryRed, size: 18),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: primaryDark)),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController ctrl,
    String hint, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: primaryDark)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FA),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE0E0E0)),
          ),
          child: TextField(
            controller:   ctrl,
            keyboardType: keyboardType,
            maxLines:     maxLines,
            style: const TextStyle(
                fontSize: 13, color: primaryDark),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(
                  color: Colors.grey, fontSize: 13),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
            ),
          ),
        ),
      ],
    );
  }
}