import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:typed_data';
import '../models/category_model.dart';
import '../../users/controllers/user_controller.dart';

class AddProductController extends GetxController {
  final nameCtrl        = TextEditingController();
  final descriptionCtrl = TextEditingController();
  final priceCtrl       = TextEditingController();
  final stockCtrl       = TextEditingController();
  final imageUrlCtrl    = TextEditingController();

  // ── Dimensions (tapis) ────────────────────────────────────────────────────
  final largeurCtrl  = TextEditingController();
  final longueurCtrl = TextEditingController();
  final epaisseurCtrl = TextEditingController();
  final isDetectingDimensions = false.obs;
  final dimensionsDetected    = false.obs;

  final RxString selectedCategoryId = ''.obs;
  final RxBool   isActive           = true.obs;
  final RxBool   isLoading          = false.obs;
  final RxString error              = ''.obs;
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;

  // ── Gestion de l'image produit choisie localement ──
  final Rx<Uint8List?> pickedImageBytes = Rx<Uint8List?>(null);
  final RxString pickedImageName = ''.obs;
  final RxBool isUploadingImage = false.obs;

  static const String baseUrl = 'https://api.boutique-fflda.fr/api/v1';

  // Vérifie si la catégorie sélectionnée est "Tapis"
  bool get isTapisCategory {
    final cat = categories.firstWhereOrNull(
        (c) => c.id == selectedCategoryId.value);
    return cat?.name.toLowerCase().contains('tapis') ?? false;
  }

  // Dimensions en mètres pour l'aperçu
  String get largeurPreview {
    final v = double.tryParse(largeurCtrl.text);
    if (v == null) return '—';
    return '${(v / 100).toStringAsFixed(2)} m';
  }

  String get longueurPreview {
    final v = double.tryParse(longueurCtrl.text);
    if (v == null) return '—';
    return '${(v / 100).toStringAsFixed(2)} m';
  }

  String get epaisseurPreview {
    final v = double.tryParse(epaisseurCtrl.text);
    if (v == null) return '—';
    return '${v.toStringAsFixed(1)} cm';
  }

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

  // ── Choisir une image produit depuis l'appareil ──
  Future<void> pickImage() async {
    final picker = ImagePicker();
    final XFile? file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;

    final bytes = await file.readAsBytes();
    pickedImageBytes.value = bytes;
    pickedImageName.value = file.name;
    imageUrlCtrl.clear();
  }

  void clearPickedImage() {
    pickedImageBytes.value = null;
    pickedImageName.value = '';
  }

  // ── Upload de l'image produit vers le backend, renvoie l'URL ──
  Future<String?> _uploadImage() async {
    if (pickedImageBytes.value == null) return null;

    isUploadingImage.value = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/upload'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        pickedImageBytes.value!,
        filename: pickedImageName.value.isEmpty
            ? 'image.jpg'
            : pickedImageName.value,
      ));

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 201 || response.statusCode == 200) {
        final body = jsonDecode(response.body);
        return body['url'] as String?;
      } else {
        error.value = 'Échec de l\'upload de l\'image';
        return null;
      }
    } catch (e) {
      error.value = 'Erreur réseau lors de l\'upload';
      return null;
    } finally {
      isUploadingImage.value = false;
    }
  }

  // ── OCR : détecte les dimensions depuis un plan image ────────────────────
  Future<void> extractDimensionsFromPlan(Uint8List imageBytes, String fileName) async {
    isDetectingDimensions.value = true;
    dimensionsDetected.value    = false;
    error.value                 = '';

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/products/extract-dimensions'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(http.MultipartFile.fromBytes(
        'image',
        imageBytes,
        filename: fileName,
      ));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);

        if (data['largeur'] != null) {
          largeurCtrl.text = data['largeur'].toString();
        }
        if (data['longueur'] != null) {
          longueurCtrl.text = data['longueur'].toString();
        }
        if (data['epaisseur'] != null) {
          epaisseurCtrl.text = data['epaisseur'].toString();
        }

        dimensionsDetected.value = true;
        Get.snackbar(
          'Dimensions détectées ✅',
          'Vérifiez et corrigez si nécessaire',
          snackPosition:   SnackPosition.TOP,
          backgroundColor: const Color(0xFF1D9E75),
          colorText:       Colors.white,
          margin:          const EdgeInsets.all(16),
        );
      } else {
        error.value = 'Impossible de détecter les dimensions';
      }
    } catch (e) {
      error.value = 'Erreur OCR : $e';
    } finally {
      isDetectingDimensions.value = false;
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
    error.value     = '';

    try {
      // ── Si une image locale a été choisie, on l'upload d'abord ──
      String? finalImageUrl = imageUrlCtrl.text.trim().isEmpty
          ? null
          : imageUrlCtrl.text.trim();

      if (pickedImageBytes.value != null) {
        final uploadedUrl = await _uploadImage();
        if (uploadedUrl == null) {
          isLoading.value = false;
          return;
        }
        finalImageUrl = uploadedUrl;
      }

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');

      final body = {
        'name':        nameCtrl.text.trim(),
        'description': descriptionCtrl.text.trim(),
        'price':       double.parse(priceCtrl.text.trim()),
        'stock':       int.parse(stockCtrl.text.trim()),
        'imageUrl':    finalImageUrl,
        'categoryId':  selectedCategoryId.value,
        'isActive':    isActive.value,
        // ── Dimensions si catégorie tapis ──
        if (isTapisCategory && largeurCtrl.text.isNotEmpty)
          'largeur': double.tryParse(largeurCtrl.text),
        if (isTapisCategory && longueurCtrl.text.isNotEmpty)
          'longueur': double.tryParse(longueurCtrl.text),
        if (isTapisCategory && epaisseurCtrl.text.isNotEmpty)
          'epaisseur': double.tryParse(epaisseurCtrl.text),
      };

      final response = await http.post(
        Uri.parse('$baseUrl/products'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 201) {
        Get.snackbar(
          'Succès', 'Produit ajouté avec succès',
          backgroundColor: const Color(0xFF1D9E75),
          colorText:       Colors.white,
          snackPosition:   SnackPosition.TOP,
          margin:          const EdgeInsets.all(16),
          borderRadius:    8,
        );
          Get.offNamed('/admin/products');
      } else if (response.statusCode == 401) {
  await UserController.handleUnauthorized(); // ← ajout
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
    largeurCtrl.dispose();
    longueurCtrl.dispose();
    epaisseurCtrl.dispose();
    super.onClose();
  }
}