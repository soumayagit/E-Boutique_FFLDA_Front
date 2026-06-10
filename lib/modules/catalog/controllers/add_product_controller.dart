import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/category_model.dart';

class AddProductController extends GetxController {
  final nameCtrl        = TextEditingController();
  final descriptionCtrl = TextEditingController();
  final priceCtrl       = TextEditingController();
  final stockCtrl       = TextEditingController();
  final imageUrlCtrl    = TextEditingController();

  final RxString selectedCategoryId = ''.obs;
  final RxBool isActive    = true.obs;
  final RxBool isLoading   = false.obs;
  final RxString error     = ''.obs;
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;

  static const String baseUrl = 'http://localhost:3000/api/v1';

  @override
  void onInit() {
    super.onInit();
    fetchCategories();
  }

  Future<void> fetchCategories() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/categories'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        categories.value = data
            .map((json) => CategoryModel.fromJson(json))
            .toList();
      }
    } catch (e) {
      error.value = 'Erreur chargement catégories';
    }
  }

  Future<void> saveProduct() async {
    if (nameCtrl.text.trim().isEmpty) {
      error.value = 'Le nom est obligatoire';
      return;
    }
    if (selectedCategoryId.value.isEmpty) {
      error.value = 'Sélectionnez une catégorie';
      return;
    }
    if (priceCtrl.text.trim().isEmpty) {
      error.value = 'Le prix est obligatoire';
      return;
    }
    if (stockCtrl.text.trim().isEmpty) {
      error.value = 'Le stock est obligatoire';
      return;
    }

    isLoading.value = true;
    error.value = '';

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');

      final response = await http.post(
        Uri.parse('$baseUrl/products'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'name':        nameCtrl.text.trim(),
          'description': descriptionCtrl.text.trim(),
          'price':       double.parse(priceCtrl.text.trim()),
          'stock':       int.parse(stockCtrl.text.trim()),
          'imageUrl':    imageUrlCtrl.text.trim().isEmpty
                           ? null
                           : imageUrlCtrl.text.trim(),
          'categoryId':  selectedCategoryId.value,
          'isActive':    isActive.value,
        }),
      );

      if (response.statusCode == 201) {
        Get.snackbar(
          'Succès', 'Produit ajouté avec succès',
          backgroundColor: const Color(0xFF1D9E75),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          borderRadius: 8,
        );
        Get.back();
      } else {
        final body = jsonDecode(response.body);
        error.value = body['message'] ?? 'Erreur lors de l\'ajout';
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
    priceCtrl.dispose();
    stockCtrl.dispose();
    imageUrlCtrl.dispose();
    super.onClose();
  }
}