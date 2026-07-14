import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/product_model.dart';
import '../models/category_model.dart';

class ProductController extends GetxController {
  final RxList<ProductModel> products = <ProductModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;
  final Rx<CategoryModel?> category = Rx<CategoryModel?>(null);

  // ── FILTRES ──────────────────────────────────────────────
  final RxString activeFilter = 'Tous'.obs;

  static const String baseUrl = 'https://boutique-fflda.fr/api/v1';

@override
void onInit() {
  super.onInit();
  
  // ← SUPPRIME cette ligne qui cause la boucle :
  // ever(Get.find<ProductController>().category, (_) {});
  
  final args = Get.arguments;
  print('🔍 Arguments reçus: $args');
  
  if (args is CategoryModel) {
    category.value = args;
    fetchProducts(categoryId: args.id);
  } else if (args is Map) {
    final catId   = args['categoryId'] as String?;
    final catName = args['categoryName'] as String?;
    if (catId != null) {
      category.value = CategoryModel(
        id:        catId,
        name:      catName ?? 'Produits',
        isActive:  true,
        createdAt: DateTime.now(),
      );
      fetchProducts(categoryId: catId);
    } else {
      fetchProducts();
    }
  } else {
    fetchProducts();
  }
}

  Future<void> fetchProducts({String? categoryId, String? search}) async {
    isLoading.value = true;
    error.value = '';
    try {
      String url = '$baseUrl/products';
      final params = <String>[];
      if (categoryId != null) params.add('categoryId=$categoryId');
      if (search != null && search.isNotEmpty) {
        params.add('search=${Uri.encodeComponent(search)}');
      }
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        products.value = data
            .map((json) => ProductModel.fromJson(json))
            .toList();
      } else {
        error.value = 'Erreur chargement produits';
      }
    } catch (e) {
      error.value = 'Erreur réseau: $e';
    } finally {
      isLoading.value = false;
    }
  }

  void setFilter(String filter) {
    activeFilter.value = filter;
  }

  // ── LISTE FILTRÉE / TRIÉE ────────────────────────────────
  List<ProductModel> get filteredProducts {
  List<ProductModel> list = List.from(products.value);

  switch (activeFilter.value) {
    case 'Prix croissant':
      list.sort((a, b) => a.price.compareTo(b.price));
      break;
    case 'Nouveautés':
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      break;
    case 'En stock':
      list = list.where((p) => p.stock > 0).toList();
      break;
    case 'Tous':
    default:
      break;
  }

  return list;
}
}