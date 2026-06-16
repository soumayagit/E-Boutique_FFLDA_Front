import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String kCheckoutApiUrl = 'http://localhost:3000/api/v1';

class OrderModel {
  final String id;
  final String status;
  final double total;
  final double shippingCost;
  final DateTime createdAt;
  final List<OrderItemModel> items;

  OrderModel({
    required this.id,
    required this.status,
    required this.total,
    required this.shippingCost,
    required this.createdAt,
    required this.items,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) => OrderModel(
        id:           json['id'],
        status:       json['status'],
        total:        double.parse(json['total'].toString()),
        shippingCost: double.parse(json['shippingCost'].toString()),
        createdAt:    DateTime.parse(json['createdAt']),
        items:        (json['items'] as List<dynamic>? ?? [])
            .map((i) => OrderItemModel.fromJson(i))
            .toList(),
      );
}

class OrderItemModel {
  final String id;
  final String productName;
  final String? size;
  final double price;
  final int quantity;
  final double subtotal;

  OrderItemModel({
    required this.id,
    required this.productName,
    this.size,
    required this.price,
    required this.quantity,
    required this.subtotal,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) => OrderItemModel(
        id:          json['id'],
        productName: json['productName'],
        size:        json['size'],
        price:       double.parse(json['price'].toString()),
        quantity:    json['quantity'],
        subtotal:    double.parse(json['subtotal'].toString()),
      );
}

class CheckoutController extends GetxController {
  final step      = 1.obs;
  final isLoading = false.obs;
  final error     = ''.obs;
  final order     = Rxn<OrderModel>();

  final firstNameCtrl  = TextEditingController();
  final lastNameCtrl   = TextEditingController();
  final addressCtrl    = TextEditingController();
  final cityCtrl       = TextEditingController();
  final postalCodeCtrl = TextEditingController();
  final phoneCtrl      = TextEditingController();
  final notesCtrl      = TextEditingController();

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
      if (phoneCtrl.text.trim().isNotEmpty) {
    final phoneRegex = RegExp(r'^(\+33|0)[1-9](\d{8})$');
    if (!phoneRegex.hasMatch(phoneCtrl.text.trim().replaceAll(' ', ''))) {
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
    if (step.value > 1 && step.value < 3) {
      step.value--;
    } else {
      Get.back();
    }
  }

  Future<void> placeOrder() async {
    isLoading.value = true;
    error.value     = '';
    try {
      final token    = await _getToken();
      final response = await http.post(
        Uri.parse('$kCheckoutApiUrl/orders'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'firstName':  firstNameCtrl.text.trim(),
          'lastName':   lastNameCtrl.text.trim(),
          'address':    addressCtrl.text.trim(),
          'city':       cityCtrl.text.trim(),
          'postalCode': postalCodeCtrl.text.trim(),
          'phone':      phoneCtrl.text.trim(),
          'notes':      notesCtrl.text.trim(),
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        order.value = OrderModel.fromJson(jsonDecode(response.body));
        step.value  = 3;
      } else {
        final body  = jsonDecode(response.body);
        error.value = body['message'] ?? 'Erreur lors de la commande';
      }
    } catch (e) {
      error.value = 'Erreur de connexion';
    } finally {
      isLoading.value = false;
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
    super.onClose();
  }
}

class CheckoutPage extends GetView<CheckoutController> {
  const CheckoutPage({super.key});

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
          onTap: () {
            if (controller.step.value > 1 && controller.step.value < 3) {
              controller.step.value--;
            } else {
              Get.back();
            }
          },
          child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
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
    final isActive   = currentStep == step;
    final isDone     = currentStep > step;
    final isInactive = currentStep < step;
    return Column(
      children: [
        Container(
          width: 32, height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDone
                ? const Color(0xFF1D9E75)
                : isActive
                    ? primaryDark
                    : const Color(0xFFF0F0F0),
          ),
          child: Center(
            child: isDone
                ? const Icon(Icons.check, color: Colors.white, size: 16)
                : Text('$step',
                    style: TextStyle(
                        color: isInactive ? Colors.grey : Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(height: 4),
        Text(label,
            style: TextStyle(
                fontSize: 11,
                color: isActive ? primaryDark : Colors.grey,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.normal)),
      ],
    );
  }

  Widget _buildStepLine(bool active) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 16),
        color: active ? const Color(0xFF1D9E75) : const Color(0xFFE0E0E0),
      ),
    );
  }

  Widget _buildAddressStep(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionCard(
            icon: Icons.location_on_outlined,
            title: 'Adresse de livraison',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _buildField('Prénom *', controller.firstNameCtrl, '')),
                    const SizedBox(width: 12),
                    Expanded(child: _buildField('Nom *', controller.lastNameCtrl, '')),
                  ],
                ),
                const SizedBox(height: 12),
                _buildField('Adresse *', controller.addressCtrl, ''),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SizedBox(
                      width: 120,
                      child: _buildField('Code postal *', controller.postalCodeCtrl, ''),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _buildField('Ville *', controller.cityCtrl, '')),
                  ],
                ),
                const SizedBox(height: 12),
                _buildField('Téléphone', controller.phoneCtrl, '',
                    keyboardType: TextInputType.phone),
                const SizedBox(height: 12),
                _buildField('Notes (optionnel)', controller.notesCtrl,
                    '', maxLines: 2),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Obx(() => controller.error.value.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(controller.error.value,
                      style: const TextStyle(color: primaryRed, fontSize: 13)),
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
              icon: const Icon(Icons.arrow_forward, color: Colors.white, size: 18),
              label: const Text('Continuer vers le paiement',
                  style: TextStyle(
                      color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentStep(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSectionCard(
            icon: Icons.credit_card_outlined,
            title: 'Paiement sécurisé',
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F7FF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF185FA5).withOpacity(0.3)),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.info_outline, color: Color(0xFF185FA5), size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Paiement simulé — aucune transaction réelle.',
                          style: TextStyle(fontSize: 13, color: Color(0xFF185FA5)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _buildField('Numéro de carte', TextEditingController(),
                    '1234 5678 9012 3456'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _buildField('Expiration', TextEditingController(), 'MM/AA')),
                    const SizedBox(width: 12),
                    Expanded(child: _buildField('CVV', TextEditingController(), '123')),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Obx(() => controller.error.value.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(controller.error.value,
                      style: const TextStyle(color: primaryRed, fontSize: 13)),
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
              onPressed: controller.isLoading.value ? null : controller.placeOrder,
              icon: controller.isLoading.value
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.lock_outline, color: Colors.white, size: 18),
              label: const Text('Confirmer la commande',
                  style: TextStyle(
                      color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildConfirmationStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Container(
            width: 72, height: 72,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFE1F5EE),
            ),
            child: const Icon(Icons.check, color: Color(0xFF085041), size: 36),
          ),
          const SizedBox(height: 16),
          const Text('Commande confirmée !',
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w700, color: primaryDark)),
          const SizedBox(height: 8),
          Obx(() => Text(
            'N° ${controller.order.value?.id.substring(0, 8).toUpperCase() ?? ''}',
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          )),
          const SizedBox(height: 4),
          const Text('Un email de confirmation vous a été envoyé',
              style: TextStyle(fontSize: 13, color: Colors.grey),
              textAlign: TextAlign.center),
          const SizedBox(height: 24),
          Obx(() {
            final ord = controller.order.value;
            if (ord == null) return const SizedBox();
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
                  const Text('Récapitulatif',
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700, color: primaryDark)),
                  const SizedBox(height: 12),
                  ...ord.items.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.size != null
                                ? '${item.productName} (${item.size}) × ${item.quantity}'
                                : '${item.productName} × ${item.quantity}',
                            style: const TextStyle(fontSize: 13, color: Colors.grey),
                          ),
                        ),
                        Text('${item.subtotal.toStringAsFixed(2)} €',
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600, color: primaryDark)),
                      ],
                    ),
                  )),
                  const Divider(height: 20, thickness: 0.5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700, color: primaryDark)),
                      Text('${ord.total.toStringAsFixed(2)} €',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800, color: primaryRed)),
                    ],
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
              border: Border.all(color: const Color(0xFFF0F0F0)),
            ),
            child: Row(
              children: const [
                Icon(Icons.local_shipping_outlined, color: Color(0xFF185FA5), size: 20),
                SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Livraison estimée',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600, color: primaryDark)),
                    Text('2 à 4 jours ouvrés · Colissimo',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryDark,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Get.offAllNamed('/home'),
              child: const Text('Retour à la boutique',
                  style: TextStyle(
                      color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 24),
           // ← Nouveau bouton "Voir mes commandes"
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

          // Bouton existant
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
                      fontSize: 15, fontWeight: FontWeight.w700, color: primaryDark)),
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
                fontSize: 12, fontWeight: FontWeight.w600, color: primaryDark)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FA),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE0E0E0)),
          ),
          child: TextField(
            controller: ctrl,
            keyboardType: keyboardType,
            maxLines: maxLines,
            style: const TextStyle(fontSize: 13, color: primaryDark),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
        ),
      ],
    );
  }
}