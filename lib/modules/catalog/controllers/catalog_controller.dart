import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/category_model.dart';

class CatalogController extends GetxController {
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;

  static const String baseUrl = 'http://localhost:3000/api/v1';

  @override
  void onInit() {
    super.onInit();
    fetchCategories();
  }

  Future<void> fetchCategories() async {
    isLoading.value = true;
    error.value = '';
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
      } else {
        error.value = 'Erreur chargement catégories';
      }
    } catch (e) {
      error.value = 'Erreur réseau: $e';
    } finally {
      isLoading.value = false;
    }
  }
}