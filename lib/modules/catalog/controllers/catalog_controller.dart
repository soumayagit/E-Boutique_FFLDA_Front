import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/category_model.dart';
import '../models/product_model.dart';

class CatalogController extends GetxController {
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;

  final RxString searchQuery = ''.obs;
  final RxList<ProductModel> searchResults = <ProductModel>[].obs;
  final RxBool isSearching = false.obs;

  static const String baseUrl = 'https://boutique-fflda.fr/api/v1';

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
        headers: {
          'Content-Type': 'application/json',
          'Cache-Control': 'no-cache',
        },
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

  Future<void> searchProducts(String query) async {
  searchQuery.value = query;
  if (query.trim().isEmpty) {
    searchResults.clear();
    return;
  }
  isSearching.value = true;
  try {
    final encodedQuery = Uri.encodeComponent(query);
    final response = await http.get(
      Uri.parse('$baseUrl/products?search=$encodedQuery'),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      searchResults.value =
          data.map((json) => ProductModel.fromJson(json)).toList();
    } else {
      searchResults.clear();
    }
  } catch (e) {
    searchResults.clear();
  } finally {
    isSearching.value = false;
  }
}

  void clearSearch() {
    searchQuery.value = '';
    searchResults.clear();
  }
}