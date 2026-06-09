import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/auth_model.dart';
import '../../users/controllers/user_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthController extends GetxController {
  final emailCtrl           = TextEditingController();
  final passwordCtrl        = TextEditingController();
  final firstNameCtrl       = TextEditingController();
  final lastNameCtrl        = TextEditingController();
  final phoneCtrl           = TextEditingController();
  final confirmPasswordCtrl = TextEditingController();
  final rememberMe          = false.obs;

  final isLoading       = false.obs;
  final obscurePassword = true.obs;
  final obscureConfirm  = true.obs;
  final errorMessage    = ''.obs;

  static const baseUrl = 'http://localhost:3000/api/v1';

  void togglePassword() => obscurePassword.value = !obscurePassword.value;
  void toggleConfirm()  => obscureConfirm.value  = !obscureConfirm.value;

  @override
  void onInit() {
    super.onInit();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('remember_me') ?? false) {
      emailCtrl.text    = prefs.getString('saved_email')    ?? '';
      passwordCtrl.text = prefs.getString('saved_password') ?? '';
      rememberMe.value  = true;
    }
  }

  Future<void> _saveCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    if (rememberMe.value) {
      await prefs.setString('saved_email',    emailCtrl.text);
      await prefs.setString('saved_password', passwordCtrl.text);
      await prefs.setBool('remember_me', true);
    } else {
      await prefs.remove('saved_email');
      await prefs.remove('saved_password');
      await prefs.setBool('remember_me', false);
    }
  }

  Future<void> login() async {
    if (emailCtrl.text.isEmpty || passwordCtrl.text.isEmpty) {
      errorMessage.value = 'Veuillez remplir tous les champs';
      return;
    }

    isLoading.value    = true;
    errorMessage.value = '';

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email':    emailCtrl.text.trim(),
          'password': passwordCtrl.text,
        }),
      );

      if (response.statusCode == 200) {
  await _saveCredentials();

  final auth = AuthModel.fromJson(jsonDecode(response.body));

  // ← sauvegarde le token
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('access_token', auth.accessToken);

  // ← put permanent
  final userController = Get.put(UserController(), permanent: true);
  userController.setToken(auth.accessToken);

  Get.snackbar(
    'Succès', 'Connexion réussie',
    backgroundColor: const Color(0xFF1D9E75),
    colorText: Colors.white,
    snackPosition: SnackPosition.BOTTOM,
    margin: const EdgeInsets.all(16),
    borderRadius: 8,
  );

  Get.offAllNamed('/home');
} else {
        final body = jsonDecode(response.body);
        errorMessage.value = body['message'] ?? 'Erreur de connexion';
      }
    } catch (e) {
  errorMessage.value = 'Erreur: ${e.toString()}'; // ← voir la vraie erreur
} finally {
  isLoading.value = false;
}}

  Future<void> register() async {
    if (firstNameCtrl.text.trim().isEmpty ||
        lastNameCtrl.text.trim().isEmpty  ||
        emailCtrl.text.trim().isEmpty     ||
        passwordCtrl.text.isEmpty) {
      errorMessage.value = 'Veuillez remplir tous les champs';
      return;
    }

    if (passwordCtrl.text != confirmPasswordCtrl.text) {
      errorMessage.value = 'Les mots de passe ne correspondent pas';
      return;
    }

    if (passwordCtrl.text.length < 6) {
      errorMessage.value = 'Minimum 6 caractères';
      return;
    }

    isLoading.value    = true;
    errorMessage.value = '';

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'firstName': firstNameCtrl.text.trim(),
          'lastName':  lastNameCtrl.text.trim(),
          'email':     emailCtrl.text.trim(),
          'phone':     phoneCtrl.text.trim(),
          'password':  passwordCtrl.text,
        }),
      );

      if (response.statusCode == 201) {
        Get.snackbar(
          'Succès', 'Compte créé avec succès',
          backgroundColor: const Color(0xFF1D9E75),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          borderRadius: 8,
        );
        Get.offAllNamed('/login');
      } else {
        final body = jsonDecode(response.body);
        errorMessage.value = body['message'] ?? 'Erreur inscription';
      }
    } catch (e) {
      errorMessage.value = 'Erreur réseau';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('saved_email');
    await prefs.remove('saved_password');
    await prefs.setBool('remember_me', false);
    Get.offAllNamed('/login');
  }

  @override
  void onClose() {
    emailCtrl.dispose();
    passwordCtrl.dispose();
    firstNameCtrl.dispose();
    lastNameCtrl.dispose();
    phoneCtrl.dispose();
    confirmPasswordCtrl.dispose();
    super.onClose();
  }
}