import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class AddCategoryController extends GetxController {
  final nameCtrl        = TextEditingController();
  final descriptionCtrl = TextEditingController();
  final imageUrlCtrl    = TextEditingController();

  final RxBool isLoading = false.obs;
  final RxString error   = ''.obs;

  static const String baseUrl = 'http://localhost:3000/api/v1';

  Future<void> saveCategory() async {
    if (nameCtrl.text.trim().isEmpty) {
      error.value = 'Le nom est obligatoire';
      return;
    }

    isLoading.value = true;
    error.value = '';

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');

      final response = await http.post(
        Uri.parse('$baseUrl/categories'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'name':        nameCtrl.text.trim(),
          'description': descriptionCtrl.text.trim(),
          'imageUrl':    imageUrlCtrl.text.trim().isEmpty
                           ? null
                           : imageUrlCtrl.text.trim(),
        }),
      );

      if (response.statusCode == 201) {
        Get.snackbar(
          'Succès', 'Catégorie créée avec succès',
          backgroundColor: const Color(0xFF1D9E75),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          borderRadius: 8,
        );
        Get.back();
      } else {
        final body = jsonDecode(response.body);
        error.value = body['message'] ?? 'Erreur lors de la création';
      }
    } catch (e) {
      error.value = 'Erreur réseau';
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    nameCtrl.dispose();
    descriptionCtrl.dispose();
    imageUrlCtrl.dispose();
    super.onClose();
  }
}