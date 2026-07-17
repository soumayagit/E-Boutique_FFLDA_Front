import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';

class AddCategoryController extends GetxController {
  final nameCtrl        = TextEditingController();
  final descriptionCtrl = TextEditingController();
  final imageUrlCtrl    = TextEditingController();

  final RxBool isLoading = false.obs;
  final RxString error   = ''.obs;

  // ── Nouveau : gestion de l'image choisie localement ──
  final Rx<Uint8List?> pickedImageBytes = Rx<Uint8List?>(null);
  final RxString pickedImageName = ''.obs;
  final RxBool isUploadingImage = false.obs;

  static const String baseUrl = 'https://api.boutique-fflda.fr/api/v1';

  // ── Choisir une image depuis l'appareil ──
  Future<void> pickImage() async {
    final picker = ImagePicker();
    final XFile? file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;

    final bytes = await file.readAsBytes();
    pickedImageBytes.value = bytes;
    pickedImageName.value = file.name;
    // On vide le champ URL manuel : c'est l'image choisie qui primera
    imageUrlCtrl.clear();
  }

  void clearPickedImage() {
    pickedImageBytes.value = null;
    pickedImageName.value = '';
  }

  // ── Upload de l'image vers le backend, renvoie l'URL ──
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

  Future<void> saveCategory() async {
    if (nameCtrl.text.trim().isEmpty) {
      error.value = 'Le nom est obligatoire';
      return;
    }

    isLoading.value = true;
    error.value = '';

    try {
      // ── Si une image locale a été choisie, on l'upload d'abord ──
      String? finalImageUrl = imageUrlCtrl.text.trim().isEmpty
          ? null
          : imageUrlCtrl.text.trim();

      if (pickedImageBytes.value != null) {
        final uploadedUrl = await _uploadImage();
        if (uploadedUrl == null) {
          isLoading.value = false;
          return; // error déjà renseignée par _uploadImage()
        }
        finalImageUrl = uploadedUrl;
      }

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
          'imageUrl':    finalImageUrl,
        }),
      );

      if (response.statusCode == 201) {
        Get.snackbar(
          'Succès', 'Catégorie créée avec succès',
          backgroundColor: const Color(0xFF1D9E75),
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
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