import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/user_model.dart';

class UserController extends GetxController {
  final firstNameCtrl       = TextEditingController();
  final lastNameCtrl        = TextEditingController();
  final phoneCtrl           = TextEditingController();
  final currentPasswordCtrl = TextEditingController();
  final newPasswordCtrl     = TextEditingController();
  final confirmPasswordCtrl = TextEditingController();

  final isLoading         = false.obs;
  final isLoadingPassword = false.obs;
  final errorMessage      = ''.obs;
  final user              = Rxn<UserModel>();
  final users             = <UserModel>[].obs;

  final obscureCurrent = true.obs;
  final obscureNew     = true.obs;
  final obscureConfirm = true.obs;

static const baseUrl = 'https://api.boutique-fflda.fr/api/v1';
  String? _token;

  @override
  void onInit() {
    super.onInit();
    _loadTokenAndProfile();
  }

  Future<void> _loadTokenAndProfile() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('access_token');
  if (token == null || token.isEmpty) return;

  _token = token;

  // ── Vérification silencieuse au démarrage ────────────────────────
  // Contrairement à getProfile(), on ne redirige JAMAIS de force ici :
  // un token expiré au chargement initial doit simplement repasser
  // l'utilisateur en mode visiteur, sans snackbar ni redirection.
  try {
    final response = await http.get(
      Uri.parse('$baseUrl/users/profile'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      user.value         = UserModel.fromJson(data);
      firstNameCtrl.text = user.value?.firstName ?? '';
      lastNameCtrl.text  = user.value?.lastName  ?? '';
      phoneCtrl.text     = user.value?.phone     ?? '';
    } else if (response.statusCode == 401) {
      // Token invalide/expiré : nettoyage silencieux, pas de redirection
      await prefs.remove('access_token');
      _token     = null;
      user.value = null;
    }
  } catch (_) {
    // Erreur réseau au démarrage : on n'affiche rien, l'utilisateur
    // reste simplement en mode visiteur.
  }
}
  

  void setToken(String token) {
    _token = token;
    getProfile();
  }

  Map<String, String> get _headers => {
    'Content-Type':  'application/json',
    'Authorization': 'Bearer $_token',
  };

  // ── Méthode statique globale pour gérer les 401 ───────────────────────────
  static Future<void> handleUnauthorized() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    if (Get.isRegistered<UserController>()) {
      Get.find<UserController>().user.value = null;
    }
    Get.offAllNamed('/login');
    Get.snackbar(
      'Session expirée',
      'Veuillez vous reconnecter',
      backgroundColor: const Color(0xFFE30613),
      colorText:       Colors.white,
      snackPosition:   SnackPosition.TOP,
      margin:          const EdgeInsets.all(16),
      duration:        const Duration(seconds: 3),
    );
  }

  Future<void> getProfile() async {
    isLoading.value = true;
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/profile'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        user.value         = UserModel.fromJson(data);
        firstNameCtrl.text = user.value?.firstName ?? '';
        lastNameCtrl.text  = user.value?.lastName  ?? '';
        phoneCtrl.text     = user.value?.phone     ?? '';
      } else if (response.statusCode == 401) {
        await handleUnauthorized();
      }
    } catch (e) {
      errorMessage.value = 'Erreur réseau';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateProfile() async {
    isLoading.value    = true;
    errorMessage.value = '';
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/users/profile'),
        headers: _headers,
        body: jsonEncode({
          'firstName': firstNameCtrl.text.trim(),
          'lastName':  lastNameCtrl.text.trim(),
          'phone':     phoneCtrl.text.trim(),
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        user.value = UserModel.fromJson(data);
        Get.snackbar(
          'Succès', 'Profil mis à jour',
          backgroundColor: const Color(0xFF1D9E75),
          colorText:       Colors.white,
          snackPosition:   SnackPosition.TOP,
          margin:          const EdgeInsets.all(16),
          borderRadius:    8,
        );
      } else if (response.statusCode == 401) {
        await handleUnauthorized();
      } else {
        errorMessage.value = 'Erreur lors de la mise à jour';
      }
    } catch (e) {
      errorMessage.value = 'Erreur réseau';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updatePassword() async {
    if (newPasswordCtrl.text != confirmPasswordCtrl.text) {
      errorMessage.value = 'Les mots de passe ne correspondent pas';
      return;
    }
    isLoadingPassword.value = true;
    errorMessage.value      = '';
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/users/password'),
        headers: _headers,
        body: jsonEncode({
          'currentPassword': currentPasswordCtrl.text,
          'newPassword':     newPasswordCtrl.text,
        }),
      );
      if (response.statusCode == 200) {
        currentPasswordCtrl.clear();
        newPasswordCtrl.clear();
        confirmPasswordCtrl.clear();
        Get.snackbar(
          'Succès', 'Mot de passe modifié',
          backgroundColor: const Color(0xFF1D9E75),
          colorText:       Colors.white,
          snackPosition:   SnackPosition.TOP,
          margin:          const EdgeInsets.all(16),
          borderRadius:    8,
        );
      } else if (response.statusCode == 401) {
        await handleUnauthorized();
      } else {
        final body = jsonDecode(response.body);
        errorMessage.value = body['message'] ?? 'Erreur';
      }
    } catch (e) {
      errorMessage.value = 'Erreur réseau';
    } finally {
      isLoadingPassword.value = false;
    }
  }

  // ── ADMIN ──────────────────────────────────────────────────────────────────

  Future<void> fetchUsers() async {
    isLoading.value = true;
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        users.value = data.map((u) => UserModel.fromJson(u)).toList();
      } else if (response.statusCode == 401) {
        await handleUnauthorized();
      }
    } catch (e) {
      errorMessage.value = 'Erreur réseau';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateUserRole(String userId, String role) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/users/$userId/role'),
        headers: _headers,
        body: jsonEncode({'role': role}),
      );
      if (response.statusCode == 200) {
        final index = users.indexWhere((u) => u.id == userId);
        if (index != -1) {
          users[index] = UserModel(
            id:        users[index].id,
            email:     users[index].email,
            firstName: users[index].firstName,
            lastName:  users[index].lastName,
            phone:     users[index].phone,
            role:      role,
          );
        }
        Get.snackbar(
          'Succès', 'Rôle mis à jour',
          backgroundColor: const Color(0xFF1D9E75),
          colorText:       Colors.white,
          snackPosition:   SnackPosition.TOP,
          margin:          const EdgeInsets.all(16),
          borderRadius:    8,
        );
      } else if (response.statusCode == 401) {
        await handleUnauthorized();
      }
    } catch (e) {
      Get.snackbar(
        'Erreur', 'Impossible de modifier le rôle',
        backgroundColor: Colors.redAccent,
        colorText:       Colors.white,
        snackPosition:   SnackPosition.TOP,
        margin:          const EdgeInsets.all(16),
        borderRadius:    8,
      );
    }
  }

  @override
  void onClose() {
    firstNameCtrl.dispose();
    lastNameCtrl.dispose();
    phoneCtrl.dispose();
    currentPasswordCtrl.dispose();
    newPasswordCtrl.dispose();
    confirmPasswordCtrl.dispose();
    super.onClose();
  }
}