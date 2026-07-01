import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_boutique_front/core/widgets/main_layout.dart';
import '../../users/controllers/user_controller.dart';

const String kPromoApiUrl = 'http://localhost:3000/api/v1';

// ── Modèle ────────────────────────────────────────────────────────────────────

class PromoModel {
  final String   id;
  final String   code;
  final String   discountType;
  final double   discountValue;
  final double   minOrderAmount;
  final int?     maxUses;
  final int      usedCount;
  bool           isActive;
  final DateTime? expiresAt;
  final DateTime  createdAt;

  PromoModel({
    required this.id,
    required this.code,
    required this.discountType,
    required this.discountValue,
    required this.minOrderAmount,
    this.maxUses,
    required this.usedCount,
    required this.isActive,
    this.expiresAt,
    required this.createdAt,
  });

  factory PromoModel.fromJson(Map<String, dynamic> json) => PromoModel(
        id:             json['id'],
        code:           json['code'],
        discountType:   json['discountType'],
        discountValue:  double.parse(json['discountValue'].toString()),
        minOrderAmount: double.parse(json['minOrderAmount'].toString()),
        maxUses:        json['maxUses'],
        usedCount:      json['usedCount'] ?? 0,
        isActive:       json['isActive'],
        expiresAt:      json['expiresAt'] != null
            ? DateTime.parse(json['expiresAt'])
            : null,
        createdAt: DateTime.parse(json['createdAt']),
      );
}

// ── Controller ────────────────────────────────────────────────────────────────

class PromoController extends GetxController {
  final promos    = <PromoModel>[].obs;
  final isLoading = false.obs;
  final error     = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadPromos();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  Future<Map<String, String>> _headers() async {
    final token = await _getToken();
    return {
      'Content-Type':  'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<void> loadPromos() async {
    isLoading.value = true;
    error.value     = '';
    try {
      final response = await http.get(
        Uri.parse('$kPromoApiUrl/promo'),
        headers: await _headers(),
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        promos.assignAll(
            data.map((j) => PromoModel.fromJson(j)).toList());
      }  else if (response.statusCode == 401) {
  await UserController.handleUnauthorized(); // ← ajout
  return;
} else {
        error.value = 'Impossible de charger les codes promo';
      }
    } catch (e) {
      error.value = 'Erreur de connexion';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> createPromo({
    required String code,
    required String discountType,
    required double discountValue,
    required double minOrderAmount,
    int?     maxUses,
    bool     isActive = true,
    String?  expiresAt,
  }) async {
    try {
      final body = {
        'code':           code.toUpperCase(),
        'discountType':   discountType,
        'discountValue':  discountValue,
        'minOrderAmount': minOrderAmount,
        'isActive':       isActive,
        if (maxUses != null) 'maxUses': maxUses,
        if (expiresAt != null) 'expiresAt': expiresAt,
      };

      final response = await http.post(
        Uri.parse('$kPromoApiUrl/promo'),
        headers: await _headers(),
        body:    jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        await loadPromos();
        Get.back();
        Get.snackbar(
          'Succès', 'Code promo créé',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1D9E75),
          colorText:       Colors.white,
          margin:          const EdgeInsets.all(16),
        );
      } else {
        final data = jsonDecode(response.body);
        Get.snackbar('Erreur', data['message'] ?? 'Erreur création',
            snackPosition: SnackPosition.BOTTOM,
            margin:        const EdgeInsets.all(16));
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Erreur de connexion',
          snackPosition: SnackPosition.BOTTOM,
          margin:        const EdgeInsets.all(16));
    }
  }

  Future<void> togglePromo(String id) async {
    try {
      final response = await http.patch(
        Uri.parse('$kPromoApiUrl/promo/$id/toggle'),
        headers: await _headers(),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final idx = promos.indexWhere((p) => p.id == id);
        if (idx != -1) {
          promos[idx].isActive = !promos[idx].isActive;
          promos.refresh();
        }
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Impossible de modifier',
          snackPosition: SnackPosition.BOTTOM,
          margin:        const EdgeInsets.all(16));
    }
  }

  Future<void> deletePromo(String id) async {
    try {
      final response = await http.delete(
        Uri.parse('$kPromoApiUrl/promo/$id'),
        headers: await _headers(),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        promos.removeWhere((p) => p.id == id);
        Get.snackbar(
          'Succès', 'Code promo supprimé',
          snackPosition:   SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF0D1B3E),
          colorText:       Colors.white,
          margin:          const EdgeInsets.all(16),
        );
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Impossible de supprimer',
          snackPosition: SnackPosition.BOTTOM,
          margin:        const EdgeInsets.all(16));
    }
  }
}

// ── Page ─────────────────────────────────────────────────────────────────────

class PromoPage extends StatefulWidget {
  const PromoPage({super.key});

  @override
  State<PromoPage> createState() => _PromoPageState();
}

class _PromoPageState extends State<PromoPage> {
  static const Color primaryDark  = Color(0xFF0D1B3E);
  static const Color primaryRed   = Color(0xFFE30613);
  static const Color primaryGreen = Color(0xFF1D9E75);

  late final PromoController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(PromoController(), permanent: false);
  }

  @override
  void dispose() {
    Get.delete<PromoController>(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      title: 'Codes promo',
      child: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
              child: CircularProgressIndicator(color: primaryDark));
        }
        return Column(
          children: [
            _buildHeader(),
            Expanded(
              child: controller.promos.isEmpty
                  ? _buildEmpty()
                  : _buildList(),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Obx(() => Text(
            '${controller.promos.length} code${controller.promos.length > 1 ? 's' : ''}',
            style: const TextStyle(
                fontSize: 14, color: Colors.grey),
          )),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () => _showCreateDialog(),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryDark,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.add, color: Colors.white, size: 18),
            label: const Text('Nouveau code',
                style: TextStyle(color: Colors.white, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    return RefreshIndicator(
      onRefresh: controller.loadPromos,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Obx(() => Column(
                children: controller.promos
                    .map((promo) => _buildPromoCard(promo))
                    .toList(),
              )),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPromoCard(PromoModel promo) {
    final isExpired = promo.expiresAt != null &&
        DateTime.now().isAfter(promo.expiresAt!);
    final isFixed = promo.discountType == 'FIXED';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(12),
        border:       Border.all(
          color: promo.isActive && !isExpired
              ? const Color(0xFFF0F0F0)
              : Colors.grey.withOpacity(0.3),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Badge code
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: primaryDark,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(promo.code,
                      style: const TextStyle(
                          color:      Colors.white,
                          fontSize:   14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5)),
                ),
                const SizedBox(width: 10),

                // Badge type réduction
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: primaryRed.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    isFixed
                        ? '-${promo.discountValue.toStringAsFixed(0)}€'
                        : '-${promo.discountValue.toStringAsFixed(0)}%',
                    style: const TextStyle(
                        color:      primaryRed,
                        fontSize:   13,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                const Spacer(),

                // Toggle actif/inactif
                Switch(
                  value:           promo.isActive,
                  activeColor:     primaryGreen,
                  onChanged: (_) => controller.togglePromo(promo.id),
                ),

                // Bouton supprimer
                IconButton(
                  onPressed: () => _confirmDelete(promo),
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.grey, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _infoChip(Icons.shopping_cart_outlined,
                    'Min ${promo.minOrderAmount.toStringAsFixed(0)}€'),
                if (promo.maxUses != null)
                  _infoChip(Icons.people_outline,
                      '${promo.usedCount}/${promo.maxUses} utilisations'),
                if (promo.expiresAt != null)
                  _infoChip(
                    Icons.calendar_today_outlined,
                    'Expire le ${promo.expiresAt!.day}/${promo.expiresAt!.month}/${promo.expiresAt!.year}',
                    color: isExpired ? primaryRed : Colors.grey,
                  ),
                _infoChip(
                  promo.isActive && !isExpired
                      ? Icons.check_circle_outline
                      : Icons.cancel_outlined,
                  promo.isActive && !isExpired
                      ? 'Actif'
                      : isExpired ? 'Expiré' : 'Inactif',
                  color: promo.isActive && !isExpired
                      ? primaryGreen
                      : primaryRed,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label, {Color color = Colors.grey}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(fontSize: 12, color: color)),
      ],
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.local_offer_outlined,
              size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text('Aucun code promo',
              style: TextStyle(
                  fontSize:   18,
                  fontWeight: FontWeight.w600,
                  color:      Colors.grey)),
          const SizedBox(height: 8),
          Text('Créez votre premier code promo',
              style: TextStyle(fontSize: 14, color: Colors.grey[400])),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _showCreateDialog(),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryDark,
              padding: const EdgeInsets.symmetric(
                  horizontal: 32, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.add, color: Colors.white, size: 18),
            label: const Text('Créer un code promo',
                style: TextStyle(
                    color:      Colors.white,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  void _showCreateDialog() {
    final codeCtrl         = TextEditingController();
    final valueCtrl        = TextEditingController();
    final minAmountCtrl    = TextEditingController(text: '0');
    final maxUsesCtrl      = TextEditingController();
    String discountType    = 'PERCENTAGE';
    bool   isActive        = true;
    DateTime? expiresAt;

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          title: const Text('Nouveau code promo',
              style: TextStyle(
                  color:      primaryDark,
                  fontSize:   16,
                  fontWeight: FontWeight.w700)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Code
                _dialogField('Code promo *', codeCtrl,
                    hint: 'ex: FFLDA2026'),
                const SizedBox(height: 12),

                // Type de réduction
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Type de réduction',
                      style: TextStyle(
                          fontSize:   12,
                          fontWeight: FontWeight.w600,
                          color:      primaryDark)),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setDialogState(
                            () => discountType = 'PERCENTAGE'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 10),
                          decoration: BoxDecoration(
                            color: discountType == 'PERCENTAGE'
                                ? primaryDark
                                : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: discountType == 'PERCENTAGE'
                                    ? primaryDark
                                    : Colors.grey.shade300),
                          ),
                          child: Center(
                            child: Text('Pourcentage (%)',
                                style: TextStyle(
                                    color: discountType == 'PERCENTAGE'
                                        ? Colors.white
                                        : primaryDark,
                                    fontSize:   13,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setDialogState(
                            () => discountType = 'FIXED'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 10),
                          decoration: BoxDecoration(
                            color: discountType == 'FIXED'
                                ? primaryDark
                                : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: discountType == 'FIXED'
                                    ? primaryDark
                                    : Colors.grey.shade300),
                          ),
                          child: Center(
                            child: Text('Montant fixe (€)',
                                style: TextStyle(
                                    color: discountType == 'FIXED'
                                        ? Colors.white
                                        : primaryDark,
                                    fontSize:   13,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Valeur
                _dialogField(
                  discountType == 'PERCENTAGE'
                      ? 'Valeur (%) *'
                      : 'Valeur (€) *',
                  valueCtrl,
                  hint:         discountType == 'PERCENTAGE'
                      ? 'ex: 10'
                      : 'ex: 15',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),

                // Montant min
                _dialogField('Montant minimum (€)',
                    minAmountCtrl,
                    hint:         '0',
                    keyboardType: TextInputType.number),
                const SizedBox(height: 12),

                // Nb utilisations max
                _dialogField('Utilisations max (optionnel)',
                    maxUsesCtrl,
                    hint:         'Illimité',
                    keyboardType: TextInputType.number),
                const SizedBox(height: 12),

                // Date expiration
                GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now()
                          .add(const Duration(days: 30)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setDialogState(() => expiresAt = picked);
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color:        const Color(0xFFF8F9FA),
                      borderRadius: BorderRadius.circular(8),
                      border:       Border.all(
                          color: const Color(0xFFE0E0E0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined,
                            color: Colors.grey, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          expiresAt != null
                              ? 'Expire le ${expiresAt!.day}/${expiresAt!.month}/${expiresAt!.year}'
                              : 'Date d\'expiration (optionnel)',
                          style: TextStyle(
                              color: expiresAt != null
                                  ? primaryDark
                                  : Colors.grey,
                              fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Actif
                Row(
                  children: [
                    const Text('Actif',
                        style: TextStyle(
                            fontSize:   13,
                            color:      primaryDark,
                            fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Switch(
                      value:       isActive,
                      activeColor: primaryGreen,
                      onChanged:   (v) =>
                          setDialogState(() => isActive = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text('Annuler',
                  style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                if (codeCtrl.text.isEmpty || valueCtrl.text.isEmpty) {
                  Get.snackbar('Erreur',
                      'Le code et la valeur sont obligatoires',
                      snackPosition: SnackPosition.BOTTOM,
                      margin:        const EdgeInsets.all(16));
                  return;
                }
                controller.createPromo(
                  code:          codeCtrl.text,
                  discountType:  discountType,
                  discountValue: double.tryParse(valueCtrl.text) ?? 0,
                  minOrderAmount: double.tryParse(
                      minAmountCtrl.text) ?? 0,
                  maxUses: maxUsesCtrl.text.isNotEmpty
                      ? int.tryParse(maxUsesCtrl.text)
                      : null,
                  isActive:  isActive,
                  expiresAt: expiresAt?.toIso8601String(),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryDark,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Créer',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(PromoModel promo) {
    Get.dialog(AlertDialog(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12)),
      title: const Text('Supprimer le code',
          style: TextStyle(
              color:      primaryDark,
              fontSize:   16,
              fontWeight: FontWeight.w700)),
      content: Text(
          'Voulez-vous vraiment supprimer le code "${promo.code}" ?',
          style: const TextStyle(fontSize: 13)),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text('Annuler',
              style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: () {
            Get.back();
            controller.deletePromo(promo.id);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryRed,
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
          ),
          child: const Text('Supprimer',
              style: TextStyle(color: Colors.white)),
        ),
      ],
    ));
  }

  Widget _dialogField(
    String label,
    TextEditingController ctrl, {
    String hint           = '',
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize:   12,
                fontWeight: FontWeight.w600,
                color:      primaryDark)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color:        const Color(0xFFF8F9FA),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE0E0E0)),
          ),
          child: TextField(
            controller:   ctrl,
            keyboardType: keyboardType,
            style: const TextStyle(fontSize: 13, color: primaryDark),
            decoration: InputDecoration(
              hintText:       hint,
              hintStyle:      const TextStyle(
                  color: Colors.grey, fontSize: 13),
              border:         InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
            ),
          ),
        ),
      ],
    );
  }
}