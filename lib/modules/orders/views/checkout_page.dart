import 'dart:html' as html;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/order_model.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart';
import '../../users/controllers/user_controller.dart';
import '../../cart/controllers/cart_controller.dart';

const String kCheckoutApiUrl = 'http://localhost:3000/api/v1';

enum PaymentMethod { card, paypal, cod }

class CheckoutController extends GetxController {
  bool orderCreated          = false;
  final buttonDisabled       = false.obs;
  final step                 = 1.obs;
  final isLoading            = false.obs;
  final error                = ''.obs;
  final order                = Rxn<OrderModel>();
  final paymentMethod        = PaymentMethod.card.obs;

  // ── Validation admin (tapis sur-mesure) ─────────────────────────
  final isAwaitingValidation = false.obs;

  bool get requiresValidation {
    if (Get.isRegistered<CartController>()) {
      return Get.find<CartController>().requiresValidation;
    }
    return false;
  }

  // Promo
  final promoCode       = ''.obs;
  final promoResult     = Rxn<Map<String, dynamic>>();
  final isApplyingPromo = false.obs;
  final promoError      = ''.obs;
  final promoCtrl       = TextEditingController();

  // Champs adresse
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

  // Erreurs par champ
  final errorFirstName  = ''.obs;
  final errorLastName   = ''.obs;
  final errorAddress    = ''.obs;
  final errorPostalCode = ''.obs;
  final errorCity       = ''.obs;
  final errorPhone      = ''.obs;

  @override
  void onInit() {
    super.onInit();
    orderCreated               = false;
    buttonDisabled.value       = false;
    error.value                = '';
    step.value                 = 1;
    order.value                = null;
    promoResult.value          = null;
    promoError.value           = '';
    isAwaitingValidation.value = false;
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  // ── Promo ─────────────────────────────────────────────────────────────────

  Future<void> applyPromoCode(double orderAmount) async {
    if (promoCtrl.text.isEmpty) return;
    isApplyingPromo.value = true;
    promoError.value      = '';
    promoResult.value     = null;

    try {
      final token    = await _getToken();
      final response = await http.post(
        Uri.parse('$kCheckoutApiUrl/promo/apply'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'code':        promoCtrl.text.trim().toUpperCase(),
          'orderAmount': orderAmount,
        }),
      );

      if (response.statusCode == 401) {
        await UserController.handleUnauthorized();
        return;
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        promoResult.value = jsonDecode(response.body);
        promoCode.value   = promoCtrl.text.trim().toUpperCase();
      } else {
        final data       = jsonDecode(response.body);
        promoError.value = data['message'] is List
            ? (data['message'] as List).join(', ')
            : data['message'] ?? 'Code invalide';
      }
    } catch (e) {
      promoError.value = 'Erreur de connexion';
    } finally {
      isApplyingPromo.value = false;
    }
  }

  void removePromo() {
    promoResult.value = null;
    promoCode.value   = '';
    promoError.value  = '';
    promoCtrl.clear();
  }

  // ── Cart ──────────────────────────────────────────────────────────────────

  Future<void> checkCartAndRedirect() async {
    if (orderCreated) return;
    try {
      final token    = await _getToken();
      final response = await http.get(
        Uri.parse('$kCheckoutApiUrl/cart'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 401) {
        await UserController.handleUnauthorized();
        return;
      }
      if (response.statusCode == 200) {
        final data  = jsonDecode(response.body);
        final items = data['items'] as List<dynamic>? ?? [];
        if (items.isEmpty) {
          Get.snackbar(
            'Panier vide',
            'Ajoutez des articles avant de commander',
            backgroundColor: const Color(0xFFE30613),
            colorText:       Colors.white,
            snackPosition:   SnackPosition.BOTTOM,
          );
          Get.offAllNamed('/cart');
        }
      }
    } catch (e) {
      // ignore
    }
  }

  // ── Validation ────────────────────────────────────────────────────────────

  bool validateAddress() {
    errorFirstName.value  = '';
    errorLastName.value   = '';
    errorAddress.value    = '';
    errorPostalCode.value = '';
    errorCity.value       = '';
    errorPhone.value      = '';
    error.value           = '';

    bool isValid = true;

    if (firstNameCtrl.text.trim().isEmpty) {
      errorFirstName.value = 'Champ obligatoire';
      isValid = false;
    }
    if (lastNameCtrl.text.trim().isEmpty) {
      errorLastName.value = 'Champ obligatoire';
      isValid = false;
    }
    if (addressCtrl.text.trim().isEmpty) {
      errorAddress.value = 'Champ obligatoire';
      isValid = false;
    }
    if (postalCodeCtrl.text.trim().isEmpty) {
      errorPostalCode.value = 'Champ obligatoire';
      isValid = false;
    } else if (!RegExp(r'^\d{5}$')
        .hasMatch(postalCodeCtrl.text.trim())) {
      errorPostalCode.value = 'Code postal invalide (5 chiffres)';
      isValid = false;
    }
    if (cityCtrl.text.trim().isEmpty) {
      errorCity.value = 'Champ obligatoire';
      isValid = false;
    }
    if (phoneCtrl.text.trim().isNotEmpty) {
      if (!RegExp(r'^(\+33|0)[0-9]{9}$')
          .hasMatch(phoneCtrl.text.trim().replaceAll(' ', ''))) {
        errorPhone.value = 'Numéro invalide (ex: 0612345678)';
        isValid = false;
      }
    }

    return isValid;
  }

  // ── Navigation adresse → paiement OU validation admin ────────────
  void goToPayment() {
    if (!validateAddress()) return;
    if (requiresValidation) {
      _submitForAdminValidation();
    } else {
      step.value = 2;
    }
  }

  void goBack() {
    orderCreated         = false;
    buttonDisabled.value = false;
    if (step.value == 3) {
      Get.offAllNamed('/home');
    } else if (step.value == 2) {
      step.value = 1;
    } else {
      Get.offAllNamed('/cart');
    }
  }

  String get payBtnLabel {
    switch (paymentMethod.value) {
      case PaymentMethod.paypal: return 'Continuer vers PayPal';
      case PaymentMethod.cod:    return 'Confirmer la commande';
      default:                   return 'Payer avec Stripe →';
    }
  }

  Future<void> placeOrder() async {
    if (buttonDisabled.value || isLoading.value) return;
    buttonDisabled.value = true;
    isLoading.value      = true;

    try {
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
    } catch (e) {
      error.value          = 'Erreur: $e';
      buttonDisabled.value = false;
    } finally {
      isLoading.value = false;
    }
  }

  // ── Commande sur-mesure : envoi pour validation admin ────────────
  // Crée la commande (statut AWAITING_ADMIN_REVIEW côté backend) sans
  // jamais initier de session de paiement. Le client sera notifié une
  // fois la commande validée/chiffrée par un administrateur.
 Future<void> _submitForAdminValidation() async {
    if (buttonDisabled.value || isLoading.value) return;
    buttonDisabled.value = true;
    isLoading.value      = true;
    error.value          = '';

    try {
      final token    = await _getToken();
      final response = await http.post(
        Uri.parse('$kCheckoutApiUrl/orders'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'firstName':     firstNameCtrl.text.trim(),
          'lastName':      lastNameCtrl.text.trim(),
          'address':       addressCtrl.text.trim(),
          'city':          cityCtrl.text.trim(),
          'postalCode':    postalCodeCtrl.text.trim(),
          'phone':         phoneCtrl.text.trim(),
          'notes':         notesCtrl.text.trim(),
          'paymentMethod': 'card', // sans effet : le paiement est bloqué tant que non validé
          if (promoCode.value.isNotEmpty) 'promoCode': promoCode.value,
        }),
      );

      if (response.statusCode == 401) {
        await UserController.handleUnauthorized();
        buttonDisabled.value = false;
        isLoading.value      = false;
        return;
      }

      if (response.statusCode != 200 && response.statusCode != 201) {
        final body  = jsonDecode(response.body);
        error.value = body['message'] is List
            ? (body['message'] as List).join(', ')
            : body['message'] ?? 'Erreur lors de l\'envoi';
        buttonDisabled.value = false;
        isLoading.value      = false;
        return;
      }

      orderCreated               = true;
      order.value                = OrderModel.fromJson(jsonDecode(response.body));
      isAwaitingValidation.value = true;
if (Get.isRegistered<CartController>()) {
  Get.find<CartController>().loadCart();
}
      // ── Redirection directe vers "Mes commandes" ──────────────────
      // Le client voit immédiatement sa commande avec le statut
      // AWAITING_ADMIN_REVIEW, sans passer par l'écran de confirmation
      // du checkout.
      Get.snackbar(
        'Commande envoyée',
        'Votre commande sur-mesure a été transmise pour validation. '
        'Vous serez notifié une fois le devis prêt.',
        backgroundColor: const Color(0xFF185FA5),
        colorText:       Colors.white,
        snackPosition:   SnackPosition.TOP,
        margin:          const EdgeInsets.all(16),
        duration:        const Duration(seconds: 4),
      );

      Get.offAllNamed('/orders');
    } catch (e) {
      error.value           = 'Erreur: $e';
      buttonDisabled.value  = false;
    } finally {
      isLoading.value = false;
    }
  }
  Future<void> _processPaypalOrder() async {
    if (orderCreated) {
      Get.toNamed('/paypal-login', arguments: {
        'amount':  order.value!.total,
        'orderId': order.value!.id,
      });
      return;
    }

    error.value = '';
    try {
      final token = await _getToken();

      final orderResponse = await http.post(
        Uri.parse('$kCheckoutApiUrl/orders'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'firstName':     firstNameCtrl.text.trim(),
          'lastName':      lastNameCtrl.text.trim(),
          'address':       addressCtrl.text.trim(),
          'city':          cityCtrl.text.trim(),
          'postalCode':    postalCodeCtrl.text.trim(),
          'paymentMethod': 'paypal',
          if (promoCode.value.isNotEmpty) 'promoCode': promoCode.value,
        }),
      );

      if (orderResponse.statusCode == 401) {
        await UserController.handleUnauthorized();
        buttonDisabled.value = false;
        return;
      }

      if (orderResponse.statusCode != 200 &&
          orderResponse.statusCode != 201) {
        final body  = jsonDecode(orderResponse.body);
        error.value = body['message'] is List
            ? (body['message'] as List).join(', ')
            : body['message'] ?? 'Erreur commande';
        buttonDisabled.value = false;
        return;
      }

      orderCreated = true;
      order.value  = OrderModel.fromJson(jsonDecode(orderResponse.body));
// ── Rafraîchit le badge panier ──────────────────────────────────
if (Get.isRegistered<CartController>()) {
  Get.find<CartController>().loadCart();
}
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
      error.value          = 'Erreur: $e';
      buttonDisabled.value = false;
    }
  }

  Future<void> _processNormalOrder() async {
    if (orderCreated) {
      if (paymentMethod.value == PaymentMethod.card) {
        await _processStripeCheckout();
      } else {
        step.value = 3;
      }
      return;
    }

    error.value = '';

    try {
      final token    = await _getToken();
      final response = await http.post(
        Uri.parse('$kCheckoutApiUrl/orders'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'firstName':     firstNameCtrl.text.trim(),
          'lastName':      lastNameCtrl.text.trim(),
          'address':       addressCtrl.text.trim(),
          'city':          cityCtrl.text.trim(),
          'postalCode':    postalCodeCtrl.text.trim(),
          'phone':         phoneCtrl.text.trim(),
          'notes':         notesCtrl.text.trim(),
          'paymentMethod': paymentMethod.value.name,
          if (promoCode.value.isNotEmpty) 'promoCode': promoCode.value,
        }),
      );

      if (response.statusCode == 401) {
        await UserController.handleUnauthorized();
        buttonDisabled.value = false;
        return;
      }

      if (response.statusCode != 200 && response.statusCode != 201) {
        final body  = jsonDecode(response.body);
        error.value = body['message'] is List
            ? (body['message'] as List).join(', ')
            : body['message'] ?? 'Erreur commande';
        buttonDisabled.value = false;
        return;
      }

      orderCreated = true;
      order.value  = OrderModel.fromJson(jsonDecode(response.body));
// ── Rafraîchit le badge panier  ──────────────────────────────────
if (Get.isRegistered<CartController>()) {
  Get.find<CartController>().loadCart();
}
      if (paymentMethod.value == PaymentMethod.card) {
        await _processStripeCheckout();
      } else {
        step.value = 3;
      }
    } catch (e) {
      error.value          = 'Erreur: $e';
      buttonDisabled.value = false;
    }
  }

  Future<void> _processStripeCheckout() async {
    try {
      final token    = await _getToken();
      final response = await http.post(
        Uri.parse('$kCheckoutApiUrl/payment/create-checkout-session'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'amount':   promoResult.value != null
              ? promoResult.value!['newTotal']
              : order.value!.total,
          'currency': 'eur',
          'orderId':  order.value!.id,
        }),
      );

      if (response.statusCode == 401) {
        await UserController.handleUnauthorized();
        buttonDisabled.value = false;
        return;
      }

      if (response.statusCode != 200 && response.statusCode != 201) {
        error.value          = 'Erreur création session Stripe';
        buttonDisabled.value = false;
        return;
      }

      final data = jsonDecode(response.body);
      final url  = data['url'] as String?;

      if (url == null) {
        error.value          = 'URL Stripe manquante';
        buttonDisabled.value = false;
        return;
      }

      if (kIsWeb) {
        html.window.location.href = url;
      } else {
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } else {
          error.value          = 'Impossible d\'ouvrir Stripe';
          buttonDisabled.value = false;
        }
      }
    } catch (e) {
      error.value          = 'Erreur Stripe: $e';
      buttonDisabled.value = false;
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
    promoCtrl.dispose();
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
  static const Color primaryGreen = Color(0xFF1D9E75);

  late final CheckoutController controller;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<CheckoutController>()) {
      Get.delete<CheckoutController>(force: true);
    }
    controller = Get.put(CheckoutController());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.checkCartAndRedirect();
    });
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
            onTap: controller.goBack,
            child: const Icon(Icons.arrow_back,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text('Finaliser la commande',
                style: TextStyle(
                    color:      Colors.white,
                    fontSize:   17,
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
                        color:      isActive ? Colors.white : Colors.grey,
                        fontSize:   13,
                        fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(height: 4),
        Text(label,
            style: TextStyle(
                fontSize:   11,
                color:      isActive ? primaryDark : Colors.grey,
                fontWeight: isActive
                    ? FontWeight.w600
                    : FontWeight.normal)),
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

  // ── Adresse ───────────────────────────────────────────────────────────────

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
                            'Prénom *', controller.firstNameCtrl, '',
                            errorObs: controller.errorFirstName)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildField(
                            'Nom *', controller.lastNameCtrl, '',
                            errorObs: controller.errorLastName)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildField('Adresse *', controller.addressCtrl, '',
                        errorObs: controller.errorAddress),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 130,
                          child: _buildField('Code postal *',
                              controller.postalCodeCtrl, '',
                              keyboardType: TextInputType.number,
                              errorObs: controller.errorPostalCode),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: _buildField(
                            'Ville *', controller.cityCtrl, '',
                            errorObs: controller.errorCity)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildField('Téléphone', controller.phoneCtrl, '',
                        keyboardType: TextInputType.phone,
                        errorObs: controller.errorPhone),
                    const SizedBox(height: 12),
                    _buildField('Notes (optionnel)',
                        controller.notesCtrl,
                        'Laisser devant la porte...',
                        maxLines: 2),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // ── Bandeau info si commande sur-mesure ─────────────────
              Obx(() => controller.requiresValidation
                  ? Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color:        const Color(0xFFE6F1FB),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline,
                              color: primaryBlue, size: 16),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Votre panier contient un article sur-mesure. '
                              'Il sera d\'abord examiné par notre équipe, '
                              'qui vous enverra un devis avant tout paiement.',
                              style: TextStyle(
                                  fontSize: 12, color: primaryBlue),
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox()),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: Obx(() => ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: controller.buttonDisabled.value
                        ? Colors.grey
                        : (controller.requiresValidation
                            ? primaryBlue
                            : primaryDark),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: controller.isLoading.value ||
                          controller.buttonDisabled.value
                      ? null
                      : controller.goToPayment,
                  icon: controller.isLoading.value
                      ? const SizedBox(
                          width: 18, height: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Icon(
                          controller.requiresValidation
                              ? Icons.send_outlined
                              : Icons.arrow_forward,
                          color: Colors.white, size: 18),
                  label: Text(
                      controller.requiresValidation
                          ? 'Envoyer pour validation'
                          : 'Continuer vers le paiement',
                      style: const TextStyle(
                          color:      Colors.white,
                          fontSize:   15,
                          fontWeight: FontWeight.w600)),
                )),
              ),
              Obx(() => controller.error.value.isNotEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(controller.error.value,
                          style: const TextStyle(
                              color: primaryRed, fontSize: 13)),
                    )
                  : const SizedBox()),
            ],
          ),
        ),
      ),
    );
  }

  // ── Paiement ──────────────────────────────────────────────────────────────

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
                        color:        const Color(0xFFF8F9FA),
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
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text('Titulaire de la carte',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color:    Colors.grey)),
                              const SizedBox(height: 3),
                              Text(
                                '${controller.firstNameCtrl.text.toUpperCase()} '
                                '${controller.lastNameCtrl.text.toUpperCase()}',
                                style: const TextStyle(
                                    fontSize:      15,
                                    fontWeight:    FontWeight.w700,
                                    color:         primaryDark,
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
                            fontSize:   12,
                            fontWeight: FontWeight.w600,
                            color:      Colors.grey)),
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
                        const SizedBox(height: 16),
                        if (controller.paymentMethod.value ==
                            PaymentMethod.card)
                          _buildCardFields()
                        else
                          _buildPaypalInfo(),
                      ],
                    )),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _buildPromoSection(),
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
                width:  double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: controller.buttonDisabled.value
                        ? Colors.grey
                        : primaryGreen,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: controller.isLoading.value ||
                             controller.buttonDisabled.value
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
                        color:      Colors.white,
                        fontSize:   15,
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

  // ── Promo ─────────────────────────────────────────────────────────────────

  Widget _buildPromoSection() {
    return Obx(() {
      if (controller.promoResult.value != null) {
        final promo = controller.promoResult.value!;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color:        const Color(0xFFE1F5EE),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: const Color(0xFF1D9E75).withOpacity(0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.local_offer,
                  color: Color(0xFF1D9E75), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Code "${promo['code']}" appliqué ✅',
                      style: const TextStyle(
                          color:      Color(0xFF085041),
                          fontSize:   13,
                          fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '- ${(promo['discountAmount'] as num).toStringAsFixed(2)} € → Total : ${(promo['newTotal'] as num).toStringAsFixed(2)} €',
                      style: const TextStyle(
                          color:   Color(0xFF085041),
                          fontSize: 12),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: controller.removePromo,
                child: const Icon(Icons.close,
                    color: Color(0xFF085041), size: 18),
              ),
            ],
          ),
        );
      }

      return _buildSectionCard(
        icon:  Icons.local_offer_outlined,
        title: 'Code promo',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color:        const Color(0xFFF8F9FA),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: controller.promoError.value.isNotEmpty
                            ? primaryRed
                            : const Color(0xFFE0E0E0),
                      ),
                    ),
                    child: TextField(
                      controller: controller.promoCtrl,
                      style:      const TextStyle(
                          fontSize: 13, color: primaryDark),
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        hintText:  'ex: FFLDA2026',
                        hintStyle: TextStyle(
                            color: Colors.grey, fontSize: 13),
                        border:         InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        prefixIcon: Icon(Icons.local_offer_outlined,
                            color: Colors.grey, size: 18),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Obx(() => ElevatedButton(
                  onPressed: controller.isApplyingPromo.value
                      ? null
                      : () async {
                          final token    = await controller._getToken();
                          final response = await http.get(
                            Uri.parse('$kCheckoutApiUrl/cart'),
                            headers: {
                              'Content-Type':  'application/json',
                              'Authorization': 'Bearer $token',
                            },
                          );
                          if (response.statusCode == 200) {
                            final data  = jsonDecode(response.body);
                            final total = double.parse(
                                data['totalWithShipping'].toString());
                            controller.applyPromoCode(total);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryDark,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: controller.isApplyingPromo.value
                      ? const SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Appliquer',
                          style: TextStyle(
                              color:    Colors.white,
                              fontSize: 13)),
                )),
              ],
            ),
            if (controller.promoError.value.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(controller.promoError.value,
                    style: const TextStyle(
                        color: primaryRed, fontSize: 12)),
              ),
          ],
        ),
      );
    });
  }

  Widget _buildPaymentMethodCard({
    required PaymentMethod method,
    required IconData      icon,
    required String        title,
    required String        subtitle,
    required bool          isSelected,
  }) {
    return GestureDetector(
      onTap: () => controller.paymentMethod.value = method,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF1D9E75).withOpacity(0.05)
              : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF1D9E75)
                : const Color(0xFFE0E0E0),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF1D9E75).withOpacity(0.1)
                    : const Color(0xFFF0F2F5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon,
                  color: isSelected
                      ? const Color(0xFF1D9E75)
                      : primaryDark,
                  size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize:   13,
                          fontWeight: FontWeight.w600,
                          color:      isSelected
                              ? const Color(0xFF1D9E75)
                              : primaryDark)),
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
                  color: isSelected
                      ? const Color(0xFF1D9E75)
                      : Colors.grey,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 8, height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF1D9E75),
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
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color:        const Color(0xFFE6F1FB),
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
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color:        const Color(0xFFF8F9FA),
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
                      fontSize:   13,
                      fontWeight: FontWeight.w600,
                      color:      Color(0xFF0D1B3E))),
              SizedBox(width: 10),
              Text('Mastercard',
                  style: TextStyle(
                      fontSize:   13,
                      fontWeight: FontWeight.w600,
                      color:      Color(0xFF0D1B3E))),
              SizedBox(width: 10),
              Text('American Express',
                  style: TextStyle(
                      fontSize:   13,
                      fontWeight: FontWeight.w600,
                      color:      Color(0xFF0D1B3E))),
              Spacer(),
              Icon(Icons.security_outlined,
                  color: Color(0xFF1D9E75), size: 18),
              SizedBox(width: 4),
              Text('SSL',
                  style: TextStyle(
                      fontSize:   12,
                      color:      Color(0xFF1D9E75),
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
        color:        const Color(0xFFF0F7FF),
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
                  fontSize:   14,
                  fontWeight: FontWeight.w600,
                  color:      Color(0xFF003087))),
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

  // ── Confirmation ──────────────────────────────────────────────────────────

  Widget _buildConfirmationStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Column(
            children: [
              const SizedBox(height: 24),
              Obx(() {
                final awaiting = controller.isAwaitingValidation.value;
                return Column(
                  children: [
                    Container(
                      width: 72, height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: awaiting
                            ? const Color(0xFFE6F1FB)
                            : const Color(0xFFE1F5EE),
                      ),
                      child: Icon(
                        awaiting
                            ? Icons.hourglass_top_outlined
                            : Icons.check,
                        color: awaiting
                            ? const Color(0xFF185FA5)
                            : const Color(0xFF085041),
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      awaiting
                          ? 'Commande envoyée pour validation'
                          : 'Commande confirmée !',
                      style: const TextStyle(
                          fontSize:   22,
                          fontWeight: FontWeight.w700,
                          color:      primaryDark),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'N° ${controller.order.value?.id.substring(0, 8).toUpperCase() ?? ''}',
                      style: const TextStyle(
                          fontSize: 14, color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      awaiting
                          ? 'Votre commande contient un article sur-mesure. '
                            'Notre équipe va l\'examiner et vous enverra un '
                            'devis avant tout paiement.'
                          : 'Un email de confirmation vous a été envoyé',
                      style:     const TextStyle(
                          fontSize: 13, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  ],
                );
              }),
              const SizedBox(height: 24),
              Obx(() {
                final ord = controller.order.value;
                if (ord == null) return const SizedBox();
                final totalTVA = ord.total * 0.20 / 1.20;
                return Container(
                  width:   double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color:        Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: const Color(0xFFF0F0F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Récapitulatif',
                          style: TextStyle(
                              fontSize:   15,
                              fontWeight: FontWeight.w700,
                              color:      primaryDark)),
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
                                    color:    Colors.grey),
                              ),
                            ),
                            Text(
                                '${item.subtotal.toStringAsFixed(2)} €',
                                style: const TextStyle(
                                    fontSize:   14,
                                    fontWeight: FontWeight.w600,
                                    color:      primaryDark)),
                          ],
                        ),
                      )),
                      const Divider(height: 20, thickness: 0.5),
                      if (controller.promoResult.value != null) ...[
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Code promo (${controller.promoCode.value})',
                              style: const TextStyle(
                                  fontSize: 14,
                                  color:    Color(0xFF1D9E75)),
                            ),
                            Text(
                              '- ${(controller.promoResult.value!['discountAmount'] as num).toStringAsFixed(2)} €',
                              style: const TextStyle(
                                  fontSize:   14,
                                  fontWeight: FontWeight.w600,
                                  color:      Color(0xFF1D9E75)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Livraison',
                              style: TextStyle(
                                  fontSize: 14,
                                  color:    Colors.grey)),
                          Text(
                              '${ord.shippingCost.toStringAsFixed(2)} €',
                              style: const TextStyle(
                                  fontSize:   14,
                                  fontWeight: FontWeight.w600,
                                  color:      primaryDark)),
                        ],
                      ),
                      const Divider(height: 20, thickness: 0.5),
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total TTC',
                              style: TextStyle(
                                  fontSize:   17,
                                  fontWeight: FontWeight.w800,
                                  color:      primaryDark)),
                          Text('${ord.total.toStringAsFixed(2)} €',
                              style: const TextStyle(
                                  fontSize:   19,
                                  fontWeight: FontWeight.w800,
                                  color:      primaryRed)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'dont TVA 20% : ${totalTVA.toStringAsFixed(2)} €',
                          style: const TextStyle(
                              fontSize:  12,
                              color:     Colors.grey,
                              fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 16),
              // ── Bloc livraison masqué si en attente de validation ────
              Obx(() => controller.isAwaitingValidation.value
                  ? const SizedBox()
                  : Container(
                      width:   double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color:        const Color(0xFFF8F9FA),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: const Color(0xFFF0F0F0)),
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
                                      fontSize:   13,
                                      fontWeight: FontWeight.w600,
                                      color:      primaryDark)),
                              Text('2 à 4 jours ouvrés · Colissimo',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color:    Colors.grey)),
                            ],
                          ),
                        ],
                      ),
                    )),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity, height: 52,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side:  const BorderSide(color: primaryDark),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => Get.offAllNamed('/orders'),
                  icon: const Icon(Icons.receipt_long_outlined,
                      color: primaryDark, size: 20),
                  label: const Text('Voir mes commandes',
                      style: TextStyle(
                          color:      primaryDark,
                          fontSize:   15,
                          fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity, height: 52,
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
                          color:      Colors.white,
                          fontSize:   15,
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

  // ── Helpers ───────────────────────────────────────────────────────────────

  Widget _buildSectionCard({
    required IconData icon,
    required String   title,
    required Widget   child,
  }) {
    return Container(
      width:   double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        Colors.white,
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
                      fontSize:   15,
                      fontWeight: FontWeight.w700,
                      color:      primaryDark)),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

 Widget _buildField(
  String               label,
  TextEditingController ctrl,
  String               hint, {
  TextInputType keyboardType = TextInputType.text,
  int           maxLines     = 1,
  RxString?     errorObs,
}) {
  if (errorObs != null) {
    return Obx(() {
      final hasError = errorObs.value.isNotEmpty;
      return _buildFieldContent(
          label, ctrl, hint,
          keyboardType: keyboardType,
          maxLines:     maxLines,
          hasError:     hasError,
          errorMsg:     errorObs.value,
          onChanged:    (_) => errorObs.value = '');
    });
  }
  return _buildFieldContent(
      label, ctrl, hint,
      keyboardType: keyboardType,
      maxLines:     maxLines);
}

Widget _buildFieldContent(
  String               label,
  TextEditingController ctrl,
  String               hint, {
  TextInputType keyboardType = TextInputType.text,
  int           maxLines     = 1,
  bool          hasError     = false,
  String        errorMsg     = '',
  ValueChanged<String>? onChanged,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label,
          style: TextStyle(
              fontSize:   12,
              fontWeight: FontWeight.w600,
              color:      hasError ? primaryRed : primaryDark)),
      const SizedBox(height: 6),
      Container(
        decoration: BoxDecoration(
          color:        const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: hasError ? primaryRed : const Color(0xFFE0E0E0),
            width: hasError ? 1.5 : 1,
          ),
        ),
        child: TextField(
          controller:   ctrl,
          keyboardType: keyboardType,
          maxLines:     maxLines,
          onChanged:    onChanged,
          style: const TextStyle(fontSize: 13, color: primaryDark),
          decoration: InputDecoration(
            hintText:  hint,
            hintStyle: const TextStyle(
                color: Colors.grey, fontSize: 13),
            border:         InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 10),
          ),
        ),
      ),
      if (hasError && errorMsg.isNotEmpty) ...[
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(Icons.error_outline,
                color: primaryRed, size: 12),
            const SizedBox(width: 4),
            Text(errorMsg,
                style: const TextStyle(
                    color: primaryRed, fontSize: 11)),
          ],
        ),
      ],
    ],
  );
}
}